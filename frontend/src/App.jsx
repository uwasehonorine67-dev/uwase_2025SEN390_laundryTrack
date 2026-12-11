import { useEffect, useState } from 'react';

const API = 'http://127.0.0.1:4000/api';

async function apiRequest(path, options) {
  let response;
  try {
    response = await fetch(API + path, options);
  } catch (error) {
    if (error instanceof TypeError) {
      throw new Error('Cannot reach the local LaundryTrack API. Check that the backend is running.');
    }
    throw error;
  }

  const text = await response.text();
  let payload = null;
  if (text) {
    try {
      payload = JSON.parse(text);
    } catch (error) {
      if (error instanceof SyntaxError) {
        payload = text;
      } else {
        throw error;
      }
    }
  }

  if (!response.ok) {
    const message = payload && typeof payload === 'object' && typeof payload.error === 'string'
      ? payload.error
      : (typeof payload === 'string' ? payload : `Request failed (${response.status})`);
    throw new Error(message);
  }

  return payload;
}

async function get(path) {
  return apiRequest(path);
}

function errorMessage(error) {
  return error instanceof Error ? error.message : 'An unexpected error occurred.';
}

function matchesSearch(values, term) {
  const query = term.trim().toLowerCase();
  return values.some((value) => String(value ?? '').toLowerCase().includes(query));
}

export default function App() {
  const [tab, setTab] = useState('Overview');
  const [health, setHealth] = useState(null);
  const [orders, setOrders] = useState([]);
  const [customers, setCustomers] = useState([]);
  const [services, setServices] = useState([]);
  const [claims, setClaims] = useState([]);
  const [feedback, setFeedback] = useState(null);
  const [busy, setBusy] = useState(false);
  const [customerSearch, setCustomerSearch] = useState('');
  const [orderSearch, setOrderSearch] = useState('');
  const [dashboardSearch, setDashboardSearch] = useState('');

  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [customer, setCustomer] = useState('');
  const [service, setService] = useState('');
  const [qty, setQty] = useState(1);
  const [due, setDue] = useState('');
  const [claimOrder, setClaimOrder] = useState('');
  const [claimItem, setClaimItem] = useState('');
  const [claimDetails, setClaimDetails] = useState('');
  const [compensation, setCompensation] = useState(0);

  async function refresh() {
    try {
      const [healthData, orderData, customerData, serviceData, claimData] = await Promise.all([
        get('/health'),
        get('/orders'),
        get('/customers'),
        get('/services'),
        get('/damage-claims')
      ]);
      setHealth(healthData.database);
      setOrders(orderData);
      setCustomers(customerData);
      setServices(serviceData);
      setClaims(claimData);
      return null;
    } catch (error) {
      return errorMessage(error);
    }
  }

  useEffect(() => {
    let active = true;
    refresh().then((error) => {
      if (active && error) {
        setFeedback({ type: 'error', text: `Could not load LaundryTrack data: ${error}` });
      }
    });
    return () => {
      active = false;
    };
  }, []);

  async function runAction({ pending, success, failure, action }) {
    setBusy(true);
    setFeedback({ type: 'info', text: pending });
    try {
      const result = await action();
      const refreshError = await refresh();
      const successText = typeof success === 'function' ? success(result) : success;
      setFeedback(refreshError
        ? { type: 'warning', text: `${successText} Data refresh failed: ${refreshError}` }
        : { type: 'success', text: successText });
    } catch (error) {
      setFeedback({ type: 'error', text: `${failure}: ${errorMessage(error)}` });
    } finally {
      setBusy(false);
    }
  }

  async function addCustomer(event) {
    event.preventDefault();
    const savedName = name.trim();
    await runAction({
      pending: 'Saving customer...',
      success: `Customer "${savedName}" registered successfully.`,
      failure: 'Could not register customer',
      action: async () => {
        await apiRequest('/customers', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ full_name: savedName, phone: phone.trim(), email: email.trim() || null })
        });
        setName('');
        setPhone('');
        setEmail('');
      }
    });
  }

  async function addOrder(event) {
    event.preventDefault();
    await runAction({
      pending: 'Creating order...',
      success: (result) => `Order #${result.order_id} created successfully.`,
      failure: 'Could not create order',
      action: () => apiRequest('/orders', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          customer_id: Number(customer),
          due_date: due || null,
          items: [{ service_id: Number(service), quantity: Number(qty) }]
        })
      })
    });
  }

  async function submitClaim(event) {
    event.preventDefault();
    const orderId = Number(claimOrder);
    await runAction({
      pending: 'Submitting damage claim...',
      success: `Damage claim for order #${orderId} recorded successfully.`,
      failure: `Could not record claim for order #${orderId}`,
      action: async () => {
        await apiRequest('/damage-claims', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            order_id: orderId,
            item_description: claimItem.trim(),
            claim_details: claimDetails.trim(),
            compensation_amount: Number(compensation)
          })
        });
        setClaimItem('');
        setClaimDetails('');
        setCompensation(0);
      }
    });
  }

  const income = orders.reduce((sum, order) => sum + Number(order.PAID || 0), 0);
  const pendingOrders = orders.filter((order) =>
    ['RECEIVED', 'IN_PROGRESS', 'READY', 'UNPAID'].includes(order.ORDER_STATUS)
  ).length;
  const customerSearchTerm = customerSearch.trim().toLowerCase();
  const filteredCustomers = customers.filter((item) =>
    matchesSearch([item.CUSTOMER_ID, item.FULL_NAME, item.PHONE, item.EMAIL], customerSearchTerm)
  );
  const orderSearchTerm = orderSearch.trim().toLowerCase();
  const filteredOrders = orders.filter((order) =>
    matchesSearch([order.ORDER_ID, order.FULL_NAME, order.ORDER_STATUS, order.DUE_DATE], orderSearchTerm)
  );
  const dashboardSearchTerm = dashboardSearch.trim().toLowerCase();
  const dashboardCustomers = dashboardSearchTerm
    ? customers.filter((item) =>
        matchesSearch([item.CUSTOMER_ID, item.FULL_NAME, item.PHONE, item.EMAIL], dashboardSearchTerm)
      )
    : [];
  const dashboardOrders = dashboardSearchTerm
    ? orders.filter((order) =>
        matchesSearch([order.ORDER_ID, order.FULL_NAME, order.ORDER_STATUS, order.DUE_DATE], dashboardSearchTerm)
      )
    : [];

  return (
    <div className="min-h-screen">
      <header className="flex items-center justify-between bg-slate-900 px-8 py-5 text-white">
        <div>
          <h1 className="text-2xl font-bold">LaundryTrack</h1>
          <p className="text-sm text-slate-400">Laundry operations dashboard</p>
        </div>
        <div className="text-sm">
          {health ? `Connected · ${health.PDB}` : 'Checking Oracle connection…'}
        </div>
      </header>

      <main className="mx-auto max-w-7xl p-6">
        <nav className="mb-6 flex flex-wrap gap-2" aria-label="Main navigation">
          {['Overview', 'Orders', 'Customers', 'New Order', 'Claims'].map((item) => (
            <button
              key={item}
              type="button"
              onClick={() => {
                setTab(item);
                setFeedback(null);
              }}
              className={`rounded-xl px-4 py-2 font-medium ${
                tab === item ? 'bg-blue-600 text-white' : 'bg-white hover:bg-slate-200'
              }`}
            >
              {item}
            </button>
          ))}
        </nav>

        {feedback && (
          <div
            role={feedback.type === 'error' ? 'alert' : 'status'}
            aria-live={feedback.type === 'error' ? 'assertive' : 'polite'}
            className={`mb-4 flex items-start justify-between gap-4 rounded-lg p-3 text-sm ${
              feedback.type === 'success'
                ? 'bg-green-100 text-green-800'
                : feedback.type === 'warning'
                  ? 'bg-amber-100 text-amber-900'
                  : feedback.type === 'info'
                    ? 'bg-blue-100 text-blue-900'
                    : 'bg-red-100 text-red-700'
            }`}
          >
            <span>{feedback.text}</span>
            <button
              type="button"
              onClick={() => setFeedback(null)}
              className="shrink-0 font-semibold"
              aria-label="Dismiss message"
            >
              Dismiss
            </button>
          </div>
        )}

        {tab === 'Overview' && (
          <>
            <section className="mb-6 rounded-2xl bg-white p-5 shadow-sm">
              <h2 className="mb-3 text-lg font-semibold">Search customers and orders</h2>
              <SearchInput
                label="Search all records"
                value={dashboardSearch}
                onChange={setDashboardSearch}
                placeholder="Customer name, phone, email, order ID, or status"
              />
              {dashboardSearchTerm && (
                <div className="grid gap-5 md:grid-cols-2">
                  <section>
                    <h3 className="mb-2 font-semibold">Customers ({dashboardCustomers.length})</h3>
                    {dashboardCustomers.map((item) => (
                      <button
                        key={item.CUSTOMER_ID}
                        type="button"
                        onClick={() => {
                          setCustomerSearch(dashboardSearch);
                          setTab('Customers');
                        }}
                        className="block w-full border-b py-2 text-left hover:bg-slate-50"
                      >
                        {item.FULL_NAME} · {item.PHONE}
                      </button>
                    ))}
                    {!dashboardCustomers.length && <p className="text-sm text-slate-500">No matching customers.</p>}
                  </section>
                  <section>
                    <h3 className="mb-2 font-semibold">Orders ({dashboardOrders.length})</h3>
                    {dashboardOrders.map((order) => (
                      <button
                        key={order.ORDER_ID}
                        type="button"
                        onClick={() => {
                          setOrderSearch(dashboardSearch);
                          setTab('Orders');
                        }}
                        className="block w-full border-b py-2 text-left hover:bg-slate-50"
                      >
                        Order #{order.ORDER_ID} · {order.FULL_NAME} · {order.ORDER_STATUS}
                      </button>
                    ))}
                    {!dashboardOrders.length && <p className="text-sm text-slate-500">No matching orders.</p>}
                  </section>
                </div>
              )}
            </section>
            <div className="grid gap-4 md:grid-cols-3">
              <Stat title="Orders" value={orders.length} />
              <Stat title="Pending orders" value={pendingOrders} />
              <Stat title="Payments recorded" value={`${income.toLocaleString()} RWF`} />
            </div>
            <section className="mt-6 rounded-2xl bg-white p-5 shadow-sm">
              <h2 className="mb-3 text-lg font-semibold">Recent orders</h2>
              <OrderTable orders={orders.slice(0, 8)} runAction={runAction} setFeedback={setFeedback} busy={busy} />
            </section>
          </>
        )}

        {tab === 'Orders' && (
          <section className="rounded-2xl bg-white p-5">
            <h2 className="mb-3 text-lg font-semibold">All orders</h2>
            <SearchInput
              label="Search orders"
              value={orderSearch}
              onChange={setOrderSearch}
              placeholder="Order ID, customer, status, or due date"
            />
            <OrderTable
              orders={filteredOrders}
              runAction={runAction}
              setFeedback={setFeedback}
              busy={busy}
              emptyMessage={orderSearchTerm ? 'No orders match your search.' : 'No orders yet.'}
            />
          </section>
        )}

        {tab === 'Customers' && (
          <section className="grid gap-5 lg:grid-cols-2">
            <form onSubmit={addCustomer} className="space-y-3 rounded-2xl bg-white p-5">
              <h2 className="text-lg font-semibold">Register customer</h2>
              <Field label="Full name" value={name} set={setName} />
              <Field label="Phone" value={phone} set={setPhone} />
              <Field label="Email (optional)" value={email} set={setEmail} required={false} />
              <button disabled={busy} className="rounded-lg bg-blue-600 px-4 py-2 text-white disabled:opacity-50">
                Save customer
              </button>
            </form>
            <section className="rounded-2xl bg-white p-5">
              <h2 className="mb-3 font-semibold">Customers</h2>
              <SearchInput
                label="Search customers"
                value={customerSearch}
                onChange={setCustomerSearch}
                placeholder="Name, phone, email, or customer ID"
              />
              {filteredCustomers.map((item) => (
                <p key={item.CUSTOMER_ID} className="border-b py-2">
                  {item.FULL_NAME} · {item.PHONE}
                </p>
              ))}
              {!filteredCustomers.length && (
                <p className="text-slate-500">
                  {customerSearchTerm ? 'No customers match your search.' : 'No customers recorded.'}
                </p>
              )}
            </section>
          </section>
        )}

        {tab === 'Claims' && (
          <section className="grid gap-5 lg:grid-cols-2">
            <form onSubmit={submitClaim} className="space-y-3 rounded-2xl bg-white p-5">
              <h2 className="text-lg font-semibold">Record damage / missing-item claim</h2>
              <label className="block text-sm">
                Order
                <select
                  required
                  value={claimOrder}
                  onChange={(event) => setClaimOrder(event.target.value)}
                  className="mt-1 block w-full rounded-lg border p-2"
                >
                  <option value="">Choose order</option>
                  {orders.map((order) => (
                    <option key={order.ORDER_ID} value={order.ORDER_ID}>
                      #{order.ORDER_ID} — {order.FULL_NAME}
                    </option>
                  ))}
                </select>
              </label>
              <Field label="Item description" value={claimItem} set={setClaimItem} />
              <label className="block text-sm">
                Claim details
                <textarea
                  required
                  value={claimDetails}
                  onChange={(event) => setClaimDetails(event.target.value)}
                  className="mt-1 block w-full rounded-lg border p-2"
                />
              </label>
              <Field
                label="Compensation (RWF)"
                value={compensation}
                set={setCompensation}
                type="number"
                min="0"
              />
              <button disabled={busy} className="rounded-lg bg-blue-600 px-4 py-2 text-white disabled:opacity-50">
                Save claim
              </button>
            </form>
            <section className="rounded-2xl bg-white p-5">
              <h2 className="mb-3 font-semibold">Recorded claims</h2>
              {claims.map((claim) => (
                <div key={claim.CLAIM_ID} className="border-b py-2 text-sm">
                  <strong>Order #{claim.ORDER_ID}</strong> · {claim.ITEM_DESCRIPTION}
                  <p>{claim.CLAIM_DETAILS}</p>
                  <p>
                    Compensation: {Number(claim.COMPENSATION_AMOUNT).toLocaleString()} RWF · {claim.CLAIM_STATUS}
                  </p>
                </div>
              ))}
              {!claims.length && <p className="text-slate-500">No claims recorded.</p>}
            </section>
          </section>
        )}

        {tab === 'New Order' && (
          <form onSubmit={addOrder} className="max-w-xl space-y-4 rounded-2xl bg-white p-5">
            <h2 className="text-lg font-semibold">Create order</h2>
            <label className="block text-sm">
              Customer
              <select
                required
                value={customer}
                onChange={(event) => setCustomer(event.target.value)}
                className="mt-1 block w-full rounded-lg border p-2"
              >
                <option value="">Select customer</option>
                {customers.map((item) => (
                  <option key={item.CUSTOMER_ID} value={item.CUSTOMER_ID}>
                    {item.FULL_NAME} ({item.PHONE})
                  </option>
                ))}
              </select>
            </label>
            <label className="block text-sm">
              Service
              <select
                required
                value={service}
                onChange={(event) => setService(event.target.value)}
                className="mt-1 block w-full rounded-lg border p-2"
              >
                <option value="">Select service</option>
                {services.map((item) => (
                  <option key={item.SERVICE_ID} value={item.SERVICE_ID}>
                    {item.SERVICE_NAME} · {Number(item.CURRENT_PRICE).toLocaleString()} RWF
                  </option>
                ))}
              </select>
            </label>
            <Field label="Quantity" value={qty} set={setQty} type="number" min="1" step="1" />
            <Field label="Due date" value={due} set={setDue} type="date" required={false} />
            <button disabled={busy} className="rounded-lg bg-blue-600 px-4 py-2 text-white disabled:opacity-50">
              Create order
            </button>
          </form>
        )}
      </main>
    </div>
  );
}

function Stat({ title, value }) {
  return (
    <div className="rounded-2xl bg-white p-5 shadow-sm">
      <p className="text-sm text-slate-500">{title}</p>
      <p className="mt-2 text-3xl font-bold">{value}</p>
    </div>
  );
}

function Field({ label, value, set, type = 'text', required = true, min, step }) {
  return (
    <label className="block text-sm">
      {label}
      <input
        required={required}
        type={type}
        value={value}
        min={min}
        step={step}
        onChange={(event) => set(event.target.value)}
        className="mt-1 block w-full rounded-lg border p-2"
      />
    </label>
  );
}

function SearchInput({ label, value, onChange, placeholder }) {
  return (
    <label className="mb-4 block max-w-xl text-sm font-medium text-slate-700">
      {label}
      <input
        type="search"
        value={value}
        onChange={(event) => onChange(event.target.value)}
        placeholder={placeholder}
        autoComplete="off"
        className="mt-1 block w-full rounded-lg border p-2 font-normal"
      />
    </label>
  );
}

function OrderTable({ orders, runAction, setFeedback, busy, emptyMessage = 'No orders yet.' }) {
  async function act(order, action) {
    let body = {};
    let path;
    let method = 'POST';
    let pending;
    let success;
    let failure;

    if (action === 'pay') {
      const amountInput = prompt(`Outstanding balance: ${order.BALANCE}. Enter payment amount:`);
      if (amountInput === null) return;
      const amount = Number(amountInput);
      if (!Number.isFinite(amount) || amount <= 0) {
        setFeedback({
          type: 'error',
          text: `Payment for order #${order.ORDER_ID} not submitted: enter an amount greater than zero.`
        });
        return;
      }
      const paymentMethod = prompt('Payment method: CASH, MOBILE_MONEY, CARD, BANK', 'CASH');
      if (!paymentMethod) return;
      body = { amount, payment_method: paymentMethod.toUpperCase() };
      path = `/orders/${order.ORDER_ID}/payments`;
      pending = `Recording payment for order #${order.ORDER_ID}...`;
      success = `Payment recorded for order #${order.ORDER_ID}.`;
      failure = `Could not record payment for order #${order.ORDER_ID}`;
    } else if (action === 'status') {
      const status = prompt('New status: RECEIVED, IN_PROGRESS, READY, UNPAID, CANCELLED', 'IN_PROGRESS');
      if (!status) return;
      body = { status: status.toUpperCase() };
      path = `/orders/${order.ORDER_ID}/status`;
      method = 'PATCH';
      pending = `Updating order #${order.ORDER_ID} status...`;
      success = `Order #${order.ORDER_ID} status updated to ${status.toUpperCase()}.`;
      failure = `Could not update order #${order.ORDER_ID}`;
    } else {
      body = { collected_by: 'Counter' };
      path = `/orders/${order.ORDER_ID}/collect`;
      pending = `Marking order #${order.ORDER_ID} as collected...`;
      success = `Order #${order.ORDER_ID} marked as collected.`;
      failure = `Could not collect order #${order.ORDER_ID}`;
    }

    await runAction({
      pending,
      success,
      failure,
      action: () => apiRequest(path, {
        method,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body)
      })
    });
  }

  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm">
        <thead>
          <tr className="border-b text-left text-slate-500">
            <th className="p-2">#</th>
            <th>Customer</th>
            <th>Status</th>
            <th>Total</th>
            <th>Paid</th>
            <th>Balance</th>
            <th>Actions</th>
          </tr>
        </thead>
        <tbody>
          {orders.map((order) => (
            <tr key={order.ORDER_ID} className="border-b">
              <td className="p-2">{order.ORDER_ID}</td>
              <td>{order.FULL_NAME}</td>
              <td><span className="rounded bg-slate-100 px-2 py-1">{order.ORDER_STATUS}</span></td>
              <td>{Number(order.TOTAL || 0).toLocaleString()}</td>
              <td>{Number(order.PAID || 0).toLocaleString()}</td>
              <td>{Number(order.BALANCE || 0).toLocaleString()}</td>
              <td className="space-x-1 whitespace-nowrap py-2">
                <button disabled={busy} onClick={() => act(order, 'status')} className="rounded bg-amber-100 px-2 py-1 disabled:opacity-50">Status</button>
                <button disabled={busy} onClick={() => act(order, 'pay')} className="rounded bg-blue-100 px-2 py-1 disabled:opacity-50">Pay</button>
                <button disabled={busy} onClick={() => act(order, 'collect')} className="rounded bg-emerald-100 px-2 py-1 disabled:opacity-50">Collect</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      {!orders.length && <p className="p-4 text-slate-500">{emptyMessage}</p>}
    </div>
  );
}
