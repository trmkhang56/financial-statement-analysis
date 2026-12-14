# Step 2: compute the 14 yearly ratios and the 5-year summary, same rules as the Excel file.
# Run after build_inputs.py: python ratios.py
import pandas as pd, numpy as np
df=pd.read_csv('inputs_k.csv')
df=df[~((df.ticker=='EDBL')&(df.fyear==2020))]
def avg(s,prev): 
    return np.where(prev.isna(), s, (s+prev)/2)
out=[]
for k,g in df.sort_values('fyear').groupby('ticker'):
    g=g.copy().reset_index(drop=True)
    p=g.shift(1)
    A=lambda c: pd.Series(avg(g[c],p[c]))
    g['current']=g.act/g.lct
    g['quick']=(g.act-g.invt.fillna(0))/g.lct
    g['cash']=g.che/g.lct
    g['debt']=g['lt']/g['at']
    g['icov']=np.where(g.xint>0, g.ebit/g.xint, np.nan)
    g['de']=np.where(g.seq>0, g['lt']/g.seq, np.nan)
    g['at_turn']=g.sale/A('at')
    g['inv_turn']=np.where(A('invt')>0, g.cogs/A('invt'), np.nan)
    g['ar_turn']=g.sale/A('ar')
    g['dio']=365/g.inv_turn
    g['gpm']=g.gp/g.sale
    g['opm']=g.ebit/g.sale
    g['roa']=g.ni/A('at')
    ae=A('seq'); ok=(g.seq>0)&(p.seq.isna()|(p.seq>0)); g['roe']=np.where(ok, g.ni/ae, np.nan)
    out.append(g)
R=pd.concat(out); R=R[R.fyear>=2020]
R.to_csv('ratios_py.csv',index=False)
cols=['current','quick','cash','debt','icov','de','at_turn','inv_turn','ar_turn','dio','roa','roe']
S=R.groupby('ticker')[cols].mean()
P=R.groupby('ticker')[['gp','ebit','sale']].sum(min_count=1)
gpsale=R.dropna(subset=['gp']).groupby('ticker')['sale'].sum()
S['gpm']=P.gp/gpsale; S['opm']=P.ebit/P.sale
S['n_years']=R.groupby('ticker').size()
pd.set_option('display.width',250); print(S.round(3))
S.to_csv('summary_py.csv')
