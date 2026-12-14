# Step 1 of the Python check: turn the SEC download into one table of inputs ($ thousands),
# applying the same documented adjustments as the Inputs sheet. Run: python build_inputs.py
import json, pandas as pd, numpy as np
D=json.load(open('../data/sec_xbrl_raw.json'))
NAMES={'FDP':'Fresh Del Monte Produce Inc.','LOCL':'Local Bounti Corp.','SDOT':'Sadot Group Inc.','RKDA':'Arcadia Biosciences Inc.',
'ALCO':'Alico Inc.','TRC':'Tejon Ranch Co.','CTVA':'Corteva Inc.','LMNR':'Limoneira Co.','EDBL':'Edible Garden AG Inc.','VFF':'Village Farms International Inc.'}
CIK={'FDP':1047340,'LOCL':1840780,'SDOT':1701756,'RKDA':1469443,'ALCO':3545,'TRC':96869,'CTVA':1755672,'LMNR':1342423,'EDBL':1809750,'VFF':1584549}
FYE={'FDP':'Last Fri of Dec','LOCL':'Dec 31','SDOT':'Dec 31','RKDA':'Dec 31','ALCO':'Sep 30','TRC':'Dec 31','CTVA':'Dec 31','LMNR':'Oct 31','EDBL':'Dec 31','VFF':'Dec 31'}
F=['at','act','lct','che','invt','sale','cogs','gp','ebit','xint','ni','lt','seq','ar']
notes=[]
def g(k,f,y):
    v=D[k].get(f,{}).get(str(y)); return None if v is None else float(v)
rows=[]
for k in D:
  for y in range(2019,2025):
    r={'ticker':k,'company':NAMES[k],'fyear':y}
    for f in F: r[f]=g(k,f,y)
    # overrides / derivations
    if k=='EDBL' and y==2021: r['lt']=g(k,'leq',y)-g(k,'seq',y); r['ebit']=-4963000.0
    if k in('CTVA','VFF') and r['ebit'] is None and g(k,'pti',y) is not None and r['xint'] is not None: r['ebit']=g(k,'pti',y)+r['xint']
    if k=='CTVA' and r['lt'] is None and g(k,'leq',y) is not None: r['lt']=g(k,'leq',y)-g(k,'seqnci',y)
    if k=='TRC' and r['sale'] is None and r['ebit'] is not None: r['sale']=r['ebit']+g(k,'tcost',y)
    if k=='RKDA' and r['xint'] is not None and r['xint']<=0: r['xint']=None
    if k=='SDOT' and y==2023: r['cogs']=707871000.0; r['gp']=9635000.0; r['ebit']=-7004000.0   # FY2023 column of the FY2024 10-K, matching revenue
    if r['gp'] is None and r['sale'] is not None and r['cogs'] is not None: r['gp']=r['sale']-r['cogs']
    if r['cogs'] is None and r['sale'] is not None and r['gp'] is not None: r['cogs']=r['sale']-r['gp']
    rows.append(r)
df=pd.DataFrame(rows)
for f in F: df[f]=df[f]/1000.0   # $ thousands
df.to_csv('inputs_k.csv',index=False)
print(df[df.fyear>=2020].groupby('ticker')[F].count().T)
