// Student: Uwase Honorine | Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
import express from 'express';
import oracledb from 'oracledb';
import cors from 'cors';
import { withConnection } from './db.js';

const app = express();
app.use(cors({ origin: 'http://localhost:5173' }));
app.use(express.json());

function respondWithDatabaseError(res, error, fallbackStatus) {
  const policyDenied = error && (
    error.errorNum === 20060 ||
    (typeof error.message === 'string' && error.message.includes('ORA-20060'))
  );
  const businessRuleError = Number.isInteger(error?.errorNum) &&
    error.errorNum >= 20110 && error.errorNum <= 20199;
  const firstLine = typeof error?.message === 'string'
    ? error.message.split(/\r?\n/, 1)[0]
    : 'Database request failed.';
  const policyDetail = firstLine.match(/^ORA-20060:\s*(.*)$/);
  const message = policyDenied
    ? `This action is blocked by the employee weekday/holiday policy${policyDetail ? `: ${policyDetail[1]}` : '.'} Please retry on a non-holiday weekend.`
    : firstLine;
  const status = policyDenied ? 403 : (error?.statusCode || (businessRuleError ? 400 : fallbackStatus));
  res.status(status).json({error:message});
}

app.get('/api/health', async (_req,res) => {
  try {
    const result = await withConnection(c => c.execute(`SELECT SYS_CONTEXT('USERENV','CON_NAME') AS PDB, USER AS DB_USER FROM dual`));
    res.json({ok:true, database:result.rows[0]});
  } catch (e) { respondWithDatabaseError(res, e, 500); }
});

app.get('/api/customers', async (_req,res) => {
  try {
    const r=await withConnection(c=>c.execute(`SELECT customer_id,full_name,phone,email,created_at FROM customers ORDER BY customer_id DESC`));
    res.json(r.rows);
  } catch(e){respondWithDatabaseError(res, e, 500);}
});
app.post('/api/customers', async (req,res) => {
  const {full_name,phone,email}=req.body;
  if(!full_name||!phone) return res.status(400).json({error:'Name and phone are required'});
  try {
    const r=await withConnection(c=>c.execute(
      `INSERT INTO customers(full_name,phone,email) VALUES(:full_name,:phone,:email) RETURNING customer_id INTO :id`,
      {full_name,phone,email:email||null,id:{dir:oracledb.BIND_OUT,type:oracledb.NUMBER}}
    ));
    res.status(201).json({customer_id:r.outBinds.id[0]});
  } catch(e){respondWithDatabaseError(res, e, 500);}
});
app.get('/api/services', async (_req,res) => {
  try {const r=await withConnection(c=>c.execute(`SELECT service_id,service_name,description,current_price FROM services WHERE active='Y' ORDER BY service_name`));res.json(r.rows);}
  catch(e){respondWithDatabaseError(res, e, 500);}
});
app.get('/api/orders', async (_req,res) => {
  try {
    const r=await withConnection(c=>c.execute(`SELECT o.order_id,c.full_name,o.order_date,o.due_date,o.order_status,
      laundrytrack_pkg.order_total(o.order_id) total,
      laundrytrack_pkg.paid_total(o.order_id) paid,
      laundrytrack_pkg.balance_due(o.order_id) balance
      FROM orders o JOIN customers c ON c.customer_id=o.customer_id ORDER BY o.order_id DESC`));
    res.json(r.rows);
  } catch(e){respondWithDatabaseError(res, e, 500);}
});
app.post('/api/orders', async (req,res) => {
  const {customer_id,due_date,notes,items}=req.body;
  const customerId=Number(customer_id);
  if(!Number.isSafeInteger(customerId)||customerId<=0||!Array.isArray(items)||!items.length) {
    return res.status(400).json({error:'Select a customer and at least one service.'});
  }
  const normalizedItems=items.map(item=>({
    serviceId:Number(item?.service_id),
    quantity:Number(item?.quantity)
  }));
  if(normalizedItems.some(item=>!Number.isSafeInteger(item.serviceId)||item.serviceId<=0||!Number.isSafeInteger(item.quantity)||item.quantity<=0)) {
    return res.status(400).json({error:'Each order item needs a valid service and a whole-number quantity greater than zero.'});
  }
  if(due_date&&(!/^\d{4}-\d{2}-\d{2}$/.test(due_date))) {
    return res.status(400).json({error:'Due date must use YYYY-MM-DD format.'});
  }
  try {
    const id=await withConnection(async c=>{
      try {
      const result=await c.execute(
        `BEGIN pr_create_order(
           p_customer_id => :customer_id,
           p_service_id => :service_id,
           p_quantity => :quantity,
           p_due_date => TO_DATE(:due_date, 'YYYY-MM-DD'),
           p_notes => :notes,
           p_order_id => :order_id
         ); END;`,
        {
          customer_id:customerId,
          service_id:normalizedItems[0].serviceId,
          quantity:normalizedItems[0].quantity,
          due_date:due_date||null,
          notes:notes||null,
          order_id:{dir:oracledb.BIND_OUT,type:oracledb.NUMBER}
        },
        {autoCommit:false}
      );
      const orderId=result.outBinds.order_id;
      if(!Number.isSafeInteger(Number(orderId))||Number(orderId)<=0) {
        throw new Error('The database did not return the new order ID.');
      }
      for(const item of normalizedItems.slice(1)){
        const itemResult=await c.execute(
          `INSERT INTO order_items(order_id,service_id,quantity,unit_price_snapshot)
           SELECT :order_id,service_id,:quantity,current_price
             FROM services
            WHERE service_id=:service_id AND active='Y'`,
          {order_id:orderId,quantity:item.quantity,service_id:item.serviceId},
          {autoCommit:false}
        );
        if(itemResult.rowsAffected!==1) {
          const error=new Error(`Service ${item.serviceId} is missing or inactive.`);
          error.statusCode=400;
          throw error;
        }
      }
      await c.commit();
      return orderId;
      } catch(error) {
      await c.rollback();
      throw error;
      }
    });
    res.status(201).json({order_id:id});
  } catch(e){respondWithDatabaseError(res, e, 500);}
});
app.post('/api/orders/:id/payments', async(req,res)=>{
  try {await withConnection(c=>c.execute(`BEGIN laundrytrack_pkg.record_payment(:id,:amount,:method,:reference); END;`,
    {id:Number(req.params.id),amount:Number(req.body.amount),method:req.body.payment_method,reference:req.body.reference||null}));res.status(201).json({ok:true});}
  catch(e){respondWithDatabaseError(res, e, 400);}
});
app.post('/api/orders/:id/collect', async(req,res)=>{
  try {await withConnection(c=>c.execute(`BEGIN laundrytrack_pkg.collect_order(:id,:collected_by); END;`,
    {id:Number(req.params.id),collected_by:req.body.collected_by||'Counter'}));res.json({ok:true});}
  catch(e){respondWithDatabaseError(res, e, 400);}
});
app.patch('/api/orders/:id/status', async(req,res)=>{
  try {await withConnection(c=>c.execute(`BEGIN laundrytrack_pkg.set_status(:id,:status,:remarks); END;`,
    {id:Number(req.params.id),status:req.body.status,remarks:req.body.remarks||null}));res.json({ok:true});}
  catch(e){respondWithDatabaseError(res, e, 400);}
});
app.get('/api/damage-claims',async(_req,res)=>{
  try{const r=await withConnection(c=>c.execute(`SELECT claim_id,order_id,item_description,claim_details,compensation_amount,claim_status,created_at FROM damage_claims ORDER BY claim_id DESC`));res.json(r.rows);}
  catch(e){respondWithDatabaseError(res, e, 500);}
});
app.post('/api/damage-claims',async(req,res)=>{
  const {order_id,item_description,claim_details,compensation_amount}=req.body;
  if(!order_id||!item_description||!claim_details)return res.status(400).json({error:'Order, item and claim details are required'});
  try{await withConnection(c=>c.execute(`INSERT INTO damage_claims(order_id,item_description,claim_details,compensation_amount) VALUES(:order_id,:item_description,:claim_details,:compensation_amount)`,{order_id:Number(order_id),item_description,claim_details,compensation_amount:Number(compensation_amount||0)}));res.status(201).json({ok:true});}
  catch(e){respondWithDatabaseError(res, e, 400);}
});
app.get('/api/reports/daily-income',async(_req,res)=>{
  try{const r=await withConnection(c=>c.execute(`SELECT NVL(SUM(amount),0) AS income FROM payments WHERE payment_date>=TRUNC(SYSDATE)`));res.json(r.rows[0]);}
  catch(e){respondWithDatabaseError(res, e, 500);}
});

const port=process.env.PORT||4000;
app.listen(port,'127.0.0.1',()=>console.log(`LaundryTrack API listening on http://127.0.0.1:${port}`));
