from pathlib import Path
import numpy as np
import pandas as pd
r=np.random.default_rng(3602026)
out=Path(__file__).resolve().parent/'data'/'raw'; out.mkdir(parents=True,exist_ok=True)
days=pd.date_range('2023-01-01','2026-11-29'); months=pd.date_range(days[0],days[-1],freq='MS'); D=len(days)
C,P,S,O,I=200000,10000,200,800000,1800000
N_PROMOTIONS,N_RETURNS,N_TARGETS,N_EXPENSES=4000,100000,40000,46000
cats=np.array(['Electronics','Home Appliances','Fashion','Furniture','Personal Care','Accessories']); cities=np.array(['Delhi','Mumbai','Bengaluru','Chennai','Kolkata','Hyderabad','Pune','Jaipur','Indore']); regions=np.array(['North','West','South','South','East','South','West','North','Central'])
def ids(p,n): return np.array([f'{p}{i:07}' for i in range(1,n+1)])
def ix(n,k): return r.choice(n,k,replace=False)
def m(x): return np.round(x,2)
cid,pid,sid,oid,iid,prid=[ids(p,n) for p,n in [('C',C),('P',P),('S',S),('O',O),('I',I),('PR',N_PROMOTIONS)]]
ci=r.integers(0,len(cities),C); reg=r.integers(0,D-60,C); reg[:2000]=0
customers=pd.DataFrame(dict(customer_id=cid,age=r.integers(18,76,C),city=cities[ci],region=regions[ci],segment=r.choice(['Mass Market','Premium','Value Seeker','Business'],C,p=[.49,.17,.29,.05]),registration_date=days[reg]))
sc=r.integers(0,len(cities),S); sc[:len(cities)]=np.arange(len(cities))
stores=pd.DataFrame(dict(store_id=sid,store_name=[f'NovaRetail Outlet {i+1:03}' for i in range(S)],city=cities[sc],region=regions[sc],store_format=r.choice(['Flagship','Standard','Express'],S),opening_date=days[0]))
pc=r.choice(6,P,p=[.18,.14,.25,.10,.15,.18]); price=m(np.clip(np.array([12000,16000,1500,12500,650,1100])[pc]*r.lognormal(0,.65,P),100,150000)); cost=m(price*r.uniform(.48,.83,P))
products=pd.DataFrame(dict(product_id=pid,product_name=[f'{cats[c]} Item {i+1:04}' for i,c in enumerate(pc)],category=cats[pc],brand=r.choice([f'Brand {i:02}' for i in range(1,41)],P),catalog_price=price,catalog_cost=cost))
ps=r.integers(0,D-14,N_PROMOTIONS); pe=np.minimum(ps+r.integers(7,61,N_PROMOTIONS),D-1); pdsc=r.choice([.05,.10,.15,.20,.25,.30],N_PROMOTIONS)
promotions=pd.DataFrame(dict(promotion_id=prid,promotion_name=[f'Campaign {i+1:04}' for i in range(N_PROMOTIONS)],promotion_type=r.choice(['Seasonal','Clearance','Loyalty','Flash Sale'],N_PROMOTIONS),start_date=days[ps],end_date=days[pe],discount_rate=pdsc))
w=np.asarray((1+.18*(days.year-2023))*np.where(np.isin(days.month,[9,10,11]),1.55,1)*np.where(days.dayofweek>=5,1.15,1)); od=np.sort(r.choice(D,O,p=w/w.sum()))
cu=np.empty(O,int); aw=r.lognormal(0,1.05,C)
for d in np.unique(od):
 a=np.arange(np.searchsorted(od,d,side="left"),np.searchsorted(od,d,side="right")); e=np.flatnonzero(reg<=d); cu[a]=r.choice(e,len(a),p=aw[e]/aw[e].sum())
st=r.integers(0,S,O)
for c in range(len(cities)):
 a=np.flatnonzero(ci[cu]==c); a=a[r.random(len(a))<.83]; st[a]=r.choice(np.flatnonzero(sc==c),len(a))
ch=r.choice(['Retail Store','Website','Mobile App'],O,p=[.46,.28,.26]); status=r.choice(['Completed','Cancelled','Failed','Pending'],O,p=[.93,.035,.025,.01]); status[(status=='Pending')&(od<D-7)]='Completed'
orders=pd.DataFrame(dict(order_id=oid,customer_id=cid[cu],store_id=sid[st],order_date=days[od],channel=ch,status=status,payment_method=r.choice(['UPI','Credit Card','Debit Card','Cash','Wallet'],O)))
orders.loc[(orders.channel!='Retail Store')&(orders.payment_method=='Cash'),'payment_method']='Cash on Delivery'
oi=np.repeat(np.arange(O),1+np.bincount(r.integers(0,O,I-O),minlength=O)); pop=r.lognormal(0,1.2,P); pp=r.choice(P,I,p=pop/pop.sum()); cat=pc[pp]; yr=np.asarray(days[od[oi]].year-2023); q=r.choice([1,2,3,4,5],I,p=[.72,.18,.07,.025,.005]); up=m(price[pp]*(1+.045*yr)*r.uniform(.96,1.04,I)); uc=m(cost[pp]*(1+.07*yr)*r.uniform(.97,1.03,I))
pr=np.full(I,-1,int); itemday=od[oi]
for d in np.unique(od):
 a=np.arange(np.searchsorted(itemday,d,side="left"),np.searchsorted(itemday,d,side="right")); a=a[r.random(len(a))<.29]; e=np.flatnonzero((ps<=d)&(pe>=d));
 if len(e): pr[a]=r.choice(e,len(a))
disc=np.where(pr>=0,pdsc[np.maximum(pr,0)],0)+np.where((cat==0)&(yr>=2),.04,0)
items=pd.DataFrame(dict(order_item_id=iid,order_id=oid[oi],product_id=pid[pp],quantity=q,unit_price=up,unit_cost=uc,discount_rate=disc,promotion_id=np.where(pr>=0,prid[np.maximum(pr,0)],'')))
valid=np.flatnonzero((status[oi]=='Completed')&(itemday<D-1)); rw=np.where(cat[valid]==2,2.8,1.)*np.where(cat[valid]==0,1.7,1.); ri=r.choice(valid,N_RETURNS,replace=False,p=rw/rw.sum()); rq=r.integers(1,q[ri]+1); rd=np.minimum(itemday[ri]+r.integers(1,31,len(ri)),D-1)
returns=pd.DataFrame(dict(return_id=ids('R',len(ri)),order_item_id=iid[ri],return_date=days[rd],returned_quantity=rq,refund_amount=m(rq*up[ri]*(1-disc[ri])),return_reason=r.choice(['Defective','Wrong Item','Changed Mind','Size Issue','Damaged'],len(ri)),recoverable=r.choice(['Yes','No'],len(ri),p=[.79,.21])))
# Targets: a planning model based on prior-year baseline assumptions, with some combinations missing.
g=pd.MultiIndex.from_product([range(S),range(len(months)),range(6)]).to_frame(index=False).sample(N_TARGETS,random_state=360); a,b,c=g.to_numpy().T
store_factor=r.lognormal(0,.3,S); t=m(store_factor[a]*np.array([220000,250000,90000,170000,45000,65000])[c]*(1+.15*(b//12))*np.where(np.isin(b%12,[8,9,10]),1.3,1)*r.uniform(.9,1.1,len(g)))
targets=pd.DataFrame(dict(target_id=ids('T',len(g)),store_id=sid[a],month=months[b],category=cats[c],revenue_target=t,gross_profit_target=m(t*.24)))
e=pd.MultiIndex.from_product([range(S),range(len(months)),range(5)]).to_frame(index=False).sample(N_EXPENSES,random_state=361); a,b,c=e.to_numpy().T
expenses=pd.DataFrame(dict(expense_id=ids('E',len(e)),store_id=sid[a],month=months[b],expense_type=np.array(['Rent','Payroll','Utilities','Logistics','Marketing'])[c],amount=m(np.array([35000,65000,9000,16000,12000])[c]*r.lognormal(0,.35,len(e))*(1+.06*(b//12)))))
# Introduce source defects after generating internally consistent transactions.
customers.loc[ix(C,2200),'city']=None; customers.loc[ix(C,600),'age']=-1; customers.loc[ix(C,700),'city']='Banglore'
orders.loc[ix(O,2400),'payment_method']=None; orders.loc[ix(O,320),'customer_id']='UNKNOWN_CUSTOMER'
items['unit_price']=items.unit_price.astype(object); a=ix(I,3600); items.loc[a,'unit_price']=items.loc[a,'unit_price'].map(lambda x:f'₹{x:,.2f}')
items['discount_rate']=items.discount_rate.astype(object); a=ix(I,3600); items.loc[a,'discount_rate']=items.loc[a,'discount_rate'].map(lambda x:f'{x*100:.0f}%')
items.loc[ix(I,600),'quantity']=-1; items.loc[ix(I,440),'product_id']='UNKNOWN_PRODUCT'; items.loc[ix(I,800),'unit_cost']=np.nan
returns.loc[ix(len(returns),900),'return_reason']=None; returns.loc[ix(len(returns),200),'return_date']=days[0]
expenses['amount']=expenses.amount.astype(object); a=ix(len(expenses),240); expenses.loc[a,'amount']=expenses.loc[a,'amount'].map(lambda x:f'{x:,.2f}')
def save(df,name):
 df=df.copy(); n=len(df)
 for c in df.columns:
  if c in ['city','region','category','segment','channel','payment_method','status','return_reason','expense_type']:
   a=ix(n,max(1,int(n*.008))); df[c]=df[c].astype(object); df.loc[a,c]=df.loc[a,c].map(lambda x:' '+x.lower()+' ' if isinstance(x,str) else x)
  if c.endswith('_date') or c=='month':
   a=ix(n,max(1,int(n*.004))); df[c]=pd.to_datetime(df[c]).dt.strftime('%Y-%m-%d'); df.loc[a,c]=pd.to_datetime(df.loc[a,c]).dt.strftime('%d/%m/%Y')
 df=pd.concat([df,df.iloc[ix(n,max(2,int(n*.003)))]],ignore_index=True).sample(frac=1,random_state=360)
 df.to_csv(out/f'{name}.csv',index=False); print(f'{name}: {len(df):,}',flush=True)
for name,df in [('customers',customers),('products',products),('stores',stores),('orders',orders),('order_items',items),('returns',returns),('sales_targets',targets),('promotions',promotions),('operating_expenses',expenses)]: save(df,name)
