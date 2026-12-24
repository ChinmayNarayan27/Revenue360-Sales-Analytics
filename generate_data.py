"""Run from project root. Preserve any existing raw data."""
from pathlib import Path
import numpy as np
import pandas as pd

folder = Path('data/raw')
folder.mkdir(parents=True, exist_ok=True)
if list(folder.glob('*.csv')):
    raise SystemExit('Use a fresh directory to avoid overwriting raw CSVs.')
rng = np.random.default_rng(360)
pick = rng.choice
months = pd.date_range('2023-01-01','2026-11-01',freq='MS')
cities = np.array('Delhi Jaipur Lucknow Mumbai Pune Surat Bengaluru Chennai Kochi Kolkata Patna Ranchi'.split())
regions = np.repeat(['North','West','South','East'],3)
cats = np.array(['Electronics','Fashion','Home','Beauty','Sports'])

def save(name, columns, values):
    df = pd.DataFrame(dict(zip(columns.split(),values)))
    # Add small, recoverable defects before duplicating exact rows.
    if name == 'customers':
        df.loc[:999,'city'] = None
        df.loc[1000:1099,'age'] = -5
        df.loc[1100:1399,'segment'] = '  REGULAR '
    if name == 'orders':
        df.loc[:1199,'payment_method'] = None
        df.loc[1200:1599,'channel'] = ' moblie app '
        df['order_date'] = df.order_date.dt.strftime('%Y-%m-%d')
        df.loc[:799,'order_date'] = pd.to_datetime(df.order_date[:800]).dt.strftime('%d/%m/%Y')
    if name == 'returns':
        df.loc[:399,'return_reason'] = None
    if name == 'operating_expenses':
        df['amount'] = df.amount.astype(str)
        df.loc[:99,'amount'] = '₹' + df.amount[:100]
    extra = df.sample(max(1,len(df)//1000),random_state=360)
    pd.concat([df,extra]).to_csv(folder/f'{name}.csv',index=False)
    print(name,len(df),len(extra))

# Eight thousand active store-months. The last 100 branches open in March 2024.
s = np.arange(200)
city = s % 12
opened = np.where(s<100,0,14)
strength = rng.uniform(.65,1.38,200)*np.array([1.13,1.2,1,.8])[city//3]
save('stores','store_id store_name city region store_format opening_date',
     [s+1,[f'{cities[i%12]} {i+1:03}' for i in s],cities[city],regions[city],
      np.where(strength>1.15,'Flagship','Standard'),months[opened]])
n = 200000
home = pick(12,n)
segment = pick(['Regular','Premium','Value'],n,p=[.55,.15,.3])
save('customers','customer_id age city region segment registration_date',
     [np.arange(1,n+1),rng.integers(18,76,n),cities[home],regions[home],segment,
      pd.Timestamp('2019-01-01')+pd.to_timedelta(rng.integers(0,1461,n),unit='D')])

p = np.arange(10000)
cat = p%5
price = (rng.uniform(.45,1.65,len(p))*np.array([2950,980,1450,620,1350])[cat]).round()
cost = (price*(np.array([.81,.48,.61,.43,.58])[cat]+rng.uniform(-.08,.08,len(p)))).round()
brands = pick('Vela Kora Arin Elio Mira Zeno'.split(),len(p))
names = [f"{brands[i]} {['Speaker','Shirt','Lamp','Serum','Racket'][i%5]} {i+1}" for i in p]
save('products','product_id product_name category brand catalog_price catalog_cost',
     [p+1,names,cats[cat],brands,price,cost])

j = np.arange(4000)
pm = j%47
types = np.array(['Loyalty','Bundle','Seasonal','Clearance'])[(j//47)%4]
rates = np.array([.05,.1,.15,.25])[(j//47)%4]
last = months+pd.offsets.MonthEnd()
last = last.where(last<=pd.Timestamp('2026-11-29'),pd.Timestamp('2026-11-29'))
save('promotions','promotion_id promotion_name promotion_type start_date end_date discount_rate',
     [j+1,[f'{types[i]} {i+1}' for i in j],types,months[pm],last[pm],rates])

season = np.array([.96,.82,1.03,.91,.96,.87,1.08,1.02,1.13,1.48,1.39,1.15])[months.month-1]
trend = season*(1+.009*np.arange(47))
volume = trend*rng.uniform(.89,1.11,47)*np.where(np.arange(47)<14,100,200)
m = np.sort(pick(47,800000,p=volume/volume.sum()))
store = np.zeros(len(m),int)
day = np.zeros(len(m),int)
for i in range(47):
    active = strength*(opened<=i)
    store[m==i] = pick(s,(m==i).sum(),p=active/active.sum())
    day[m==i] = rng.integers(0,last[i].day,(m==i).sum())
date = months[m]+pd.to_timedelta(day,unit='D')
customer = np.empty(len(m),int)
for i in range(12):
    pool = np.where(home==i)[0]
    weights = np.where(segment[pool]=='Premium',2,1)
    mask = city[store]==i
    customer[mask] = pick(pool,mask.sum(),p=weights/weights.sum())
channel = pick(['Store','Website','Mobile App'],len(m),p=[.52,.21,.27])
status = pick(['Completed','Cancelled','Failed'],len(m),p=[.923,.05,.027])
save('orders','order_id customer_id store_id order_date channel status payment_method',
     [np.arange(1,len(m)+1),customer+1,store+1,date,channel,status,pick(['Card','Upi','Wallet'],len(m))])

N = 1800000
o = np.sort(np.r_[np.arange(len(m)),pick(len(m),N-len(m))])
product = pick(p,N,p=(p+500.)**(-.6)/sum((p+500.)**(-.6)))
q = pick([1,2,3],N,p=[.78,.18,.04])
promo = m[o]+47*rng.integers(0,85,N)
promo = np.where(rng.random(N)<.32,promo,-1)
disc = np.where(promo<0,0,rates[promo])
unit = (price[product]*(1+.002*m[o])).round()
uc = (cost[product]*(1+.0024*m[o])).round()
save('order_items','order_item_id order_id product_id quantity unit_price unit_cost discount_rate promotion_id',
     [np.arange(1,N+1),o+1,product+1,q,unit,uc,disc,pd.Series(promo+1).replace(0,None).astype('Int64')])

# One unit per return, with at most one claim per line.
delay = rng.integers(1,16,N)
rd = date[o]+pd.to_timedelta(delay,unit='D')
risk = np.array([.8,2.4,.7,.4,1.])[cat[product]]*np.where(channel[o]=='Store',.7,1.3)
risk *= (status[o]=='Completed') & (rd<=last[-1])
r = pick(N,100000,replace=False,p=risk/risk.sum())
reason = pick(['Damaged','Changed Mind','Wrong Item','Defective'],len(r),p=[.19,.43,.22,.16])
reason[(cat[product[r]]==1)&(rng.random(len(r))<.62)] = 'Poor Fit'
save('returns','return_id order_item_id return_date returned_quantity refund_amount return_reason recoverable',
     [np.arange(1,len(r)+1),r+1,rd[r],1,(unit[r]*(1-disc[r])).round(2),reason,
      (~np.isin(reason,['Damaged','Defective'])).astype(int)])

# Targets use expected demand and category prices, independent of realised sales.
st,t = np.where(opened[:,None]<=np.arange(47))
base = 800000/volume.sum()*trend[t]*2.25*1.26*.923*.91
target = np.repeat(base*(.65+.35*strength[st]),5)*np.tile([3100,1030,1520,650,1420],8000)/5
target = target.round()
save('sales_targets','target_id store_id month category revenue_target gross_profit_target',
     [np.arange(1,40001),np.repeat(st+1,5),months[np.repeat(t,5)],np.tile(cats,8000),
      target,(target*np.tile([.12,.46,.33,.52,.36],8000)).round()])
k,e = np.where((np.arange(6)<5) | (np.arange(8000)[:,None]%4!=0))
expense = np.array([18000,32000,6500,8500,5000,3500])[e]*(1+t[k]*np.where(st[k]%11==0,.014,.004))
save('operating_expenses','expense_id store_id month expense_type amount',
     [np.arange(1,46001),st[k]+1,months[t[k]],np.array('Rent Payroll Utilities Logistics Marketing Repairs'.split())[e],
      (expense*rng.uniform(.85,1.15,len(k))).round()])
