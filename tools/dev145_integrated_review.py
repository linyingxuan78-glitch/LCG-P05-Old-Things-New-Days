#!/usr/bin/env python3
"""Independent DEV145 archive review; standard library only, no engine claims."""
import argparse, collections, hashlib, json, math, statistics, sys, zipfile
from pathlib import Path

def stats(xs):
    xs=sorted(xs)
    return dict(n=len(xs), median_us=statistics.median(xs), p95_us=xs[math.ceil(.95*len(xs))-1], max_us=xs[-1])

def audit(visual, realtime, linux=None):
    issues=[]
    def check(condition, message):
        if not condition: issues.append(message)
    def ledger(p): return p['cash']==80+p['revenue']-p['wholesale']+p['bonuses']
    def reset(p): return p['day']==1 and p['cash']==80 and all(p[k]==0 for k in ('stock','sales','visitors','revenue','wholesale','bonuses','ledger_days'))
    def read(path):
        return zipfile.ZipFile(path)
    def manifest(path):
        return dict(file=Path(path).name,sha256=hashlib.sha256(Path(path).read_bytes()).hexdigest())
    def logs(z, names):
        for name in names:
            lines=z.read(name).decode(errors='replace').splitlines()
            check(not any('ERROR:' in l or 'SCRIPT ERROR' in l for l in lines), f'{name}: error marker')
    with read(visual) as z:
        n=json.loads(z.read('runtime145_natural_customers.json'))
        l=json.loads(z.read('runtime145_lifecycle.json'))
        logs(z,['capture.log','import.log','performance.log'])
        pngs=sum(x.lower().endswith('.png') for x in z.namelist()); check(pngs==334,'visual: PNG count')
        check('VISUAL QA CAPTURE PASSED' in z.read('capture.log').decode(),'visual: capture marker')
    check(n['schema']==1 and n['pass'],'natural: engine gate')
    check(l['schema']==1 and l['pass'],'lifecycle: engine gate')
    check(l['days']==12 and len(l['trades'])==24 and len(l['checkpoints'])==14,'lifecycle: coverage')
    lflags=0
    for i,t in enumerate(l['trades']):
        tag=f'lifecycle trade {i+1}'
        check(t['day']==i//2+1,tag+': day')
        check(t['cash_after']==t['cash_before']-t['cost']+t['price'] and t['revenue_after']-t['revenue_before']==t['price'] and t['wholesale_after']-t['wholesale_before']==t['cost'] and t['sales_after']==t['sales_before']+1 and t['visitors_after']==t['visitors_before']+1,tag+': accounting')
        check(all(t[k] is True for k in ('duplicate_ok','sale_ok','supply_ok')),tag+': transaction flags')
        check(bool(t['released']) and all(v is True for v in t['released'].values()),tag+': release'); lflags+=len(t['released'])
    check(lflags==108,'lifecycle: release count')
    check(all(ledger(p) and p['orphans']==0 for p in l['checkpoints']),'lifecycle: checkpoint ledger/orphans')
    check(reset(l['checkpoints'][-1]),'lifecycle: reset')
    check(sum(len(p['frame_intervals_us']) for p in l['checkpoints'])==70,'lifecycle: frame count')
    check(len(n['records'])==18 and len(n['checkpoints'])==9,'natural: coverage')
    outcomes=collections.Counter(); ids=set(); summary={}
    for scenario in ('empty','affordable','ordinary'):
        rs=[r for r in n['records'] if r['scenario']==scenario]; ps=[p for p in n['checkpoints'] if p['scenario']==scenario]
        check([r['visit'] for r in rs]==list(range(1,7)),scenario+': visits')
        check([p['stage'] for p in ps]==['natural_start','natural_end','natural_reset'],scenario+': stages')
        for r in rs:
            tag=f'{scenario} visit {r["visit"]}'; sale=r['sales_delta']; outcome=r['outcome']; outcomes[outcome]+=1
            check(sale in (0,1) and r['stock_before']-r['stock_after']==sale and r['visitors_after']-r['visitors_before']==1 and r['wholesale_before']==r['wholesale_after'] and r['cash_after']-r['cash_before']==r['revenue_delta'],tag+': accounting')
            check((sale==1 and outcome=='sold' and r['revenue_delta']>0) or (sale==0 and outcome in ('out_of_stock','over_budget','declined') and r['revenue_delta']==0),tag+': outcome')
            phases=r['phases']; expected=['enter','browse','pickup','checkout','pay','exit'] if sale else ['enter','browse','decline','exit']
            check(all(p in phases for p in expected) and [phases.index(p) for p in expected if p in phases]==sorted(phases.index(p) for p in expected if p in phases),tag+': ordered state path')
            tracked=r['tracked_instances']; released=r['released']; check(set(tracked)==set(released) and list(tracked.values()).count('customer')==1 and all(v is True for v in released.values()) and not ids.intersection(tracked),tag+': tracked IDs');ids.update(tracked)
            check(r['account_ok'] and r['journey_ok'] and r['orphans']==0 and r['budget']>0 and r['target']>=0 and 0<r['ticks']<=1200,tag+': engine invariants')
        sales=sum(r['sales_delta'] for r in rs); revenue=sum(r['revenue_delta'] for r in rs)
        check(scenario!='empty' or sales==0,scenario+': empty sales');check(scenario!='affordable' or sales>0,scenario+': affordability coverage')
        check(len(ps)==3 and all(ledger(p) and p['orphans']==0 for p in ps) and reset(ps[-1]) and ps[1]['sales']==sales and ps[1]['visitors']==6 and ps[1]['revenue']==revenue,scenario+': checkpoint totals')
        check(n['summaries'][scenario]['sales']==sales and n['summaries'][scenario]['visits']==len(rs),scenario+': summary reconciliation')
        summary[scenario]=dict(visits=len(rs),sales=sales,revenue=revenue,reset_memory=ps[-1]['memory_static_bytes'])
    check(sum(len(p['frame_intervals_us']) for p in n['checkpoints'])==45,'natural: frame count')
    check(outcomes['sold']>0 and sum(outcomes.values())>outcomes['sold'],'natural: sale/refusal coverage')
    with read(realtime) as z:
        d=json.loads(z.read('runtime145_realtime.json'));logs(z,['runtime.log','import.log']); log=z.read('runtime.log').decode()
    check(d['schema']==1 and d['pass'] and d['duration_us_per_session']==180000000 and len(d['sessions'])==3,'realtime: engine/coverage')
    check(d['before_scene']['orphans']==0 and d['after_scene']['orphans']==0 and d['before_scene']['nodes']==d['after_scene']['nodes'],'realtime: scene teardown')
    frames=[]; releases=set(); sess=[]
    for i,s in enumerate(d['sessions'],1):
        tag=f'session {i}'; dur=s['duration_us']; p=s['points']; base=s['initial']; end=s['end']; r=s['reset']; f=s['sampled_frame_intervals_us']; trace=s.get('startup_orphan_trace',[])
        check(s['session']==i and dur>=180000000 and .9*dur<=s['focused_us']<=dur and s['coverage_pass'] and s['invariants_pass'],tag+': duration/focus/gates')
        check(len(trace)==5 and all(isinstance(v,int) and v>=0 for v in trace) and trace[-1]<=base['orphans'],tag+': startup trace absent or unsettled')
        check(len(p)==13 and p[0]['phase']=='live_start' and p[0]['elapsed_us']==0 and all(q['phase']=='live_sample' for q in p[1:]) and all(j*15000000<=q['elapsed_us']<=dur for j,q in enumerate(p)),tag+': checkpoint schedule')
        check(all(ledger(q) and q['account_ok'] and q['orphans']<=base['orphans'] for q in [base,*p,end,r]),tag+': ledger/orphan gate')
        check(all(q['processing'] and q['physics_processing'] for q in p),tag+': natural process')
        check(reset(r) and reset(base) and end['visitors']>=2 and end['sales']>=1 and s['reports_closed']>=1,tag+': reset and business coverage')
        check(len(f)==180 and all(isinstance(x,int) and x>0 for x in f) and s['rendered_frames']>=len(f) and s['worst_frame_interval_us']>=max(f),tag+': frames')
        rr=s['releases']; rid={x['id'] for x in rr}; check(len(rid)==len(rr) and not releases.intersection(rid) and all(x['released'] is True for x in rr),tag+': releases');releases.update(rid)
        check(sum(x['role']=='customer' for x in rr)==s['natural_departures']+s['forced_cleanup']==end['visitors'],tag+': customer reconciliation')
        check(f'DEV 145 REALTIME SESSION: session={i}' in log,tag+': log marker')
        frames.extend(f);sess.append(dict(session=i,duration_us=dur,focus_us=s['focused_us'],visitors=end['visitors'],sales=end['sales'],natural_departures=s['natural_departures'],forced_cleanup=s['forced_cleanup'],releases=len(rr),startup_orphans=trace,frame=stats(f),worst_all_frames_us=s['worst_frame_interval_us'],initial=base,end=end,reset=r))
    linux_summary=None
    if linux:
        with read(linux) as z:
            linux_summary=json.loads(z.read('native_diagnostic_xvfb/summary.json'))
    return dict(pass_=not issues,issues=issues,archives=[manifest(visual),manifest(realtime)]+([manifest(linux)] if linux else []),visual_pngs=pngs,lifecycle=dict(days=l['days'],trades=len(l['trades']),releases=lflags),natural=dict(outcomes=dict(outcomes),tracked_ids=len(ids),checkpoints=len(n['checkpoints']),scenarios=summary),realtime=dict(sessions=sess,total_frame=stats(frames),tracked_ids=len(releases),before_scene=d['before_scene'],after_scene=d['after_scene']),linux_summary=linux_summary)

def main():
    p=argparse.ArgumentParser();p.add_argument('visual');p.add_argument('realtime');p.add_argument('--linux');p.add_argument('--out',required=True);a=p.parse_args()
    try: r=audit(a.visual,a.realtime,a.linux)
    except (KeyError,ValueError,TypeError,IndexError,zipfile.BadZipFile,OSError) as e: r=dict(pass_=False,issues=[f'malformed archive: {e}'])
    Path(a.out).write_text(json.dumps(r,indent=2),encoding='utf-8');print(json.dumps(dict(pass_=r['pass_'],issues=r['issues'])));return 0 if r['pass_'] else 2
if __name__=='__main__': sys.exit(main())
