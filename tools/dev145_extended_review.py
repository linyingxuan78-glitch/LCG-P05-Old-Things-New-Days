#!/usr/bin/env python3
"""DEV 145 extended archive gate. Memory growth is reported, not certified leak-free."""
import argparse, hashlib, json, math, statistics, sys, zipfile
from pathlib import Path

DURATION=600_000_000
KEYS={'cash','day','total_sales','total_visitors','total_revenue','total_wholesale','total_goal_rewards','stock','backroom_stock','carrying','prices','condition_shelf','condition_reserve','textile_stock_variants','textile_reserve_variants','supplier_remaining','daily_history','customer_purchase_counts','customer_visit_counts'}
METRICS=('memory_static_bytes','objects','resources','nodes','orphans','draw_calls')

def stats(values):
    xs=sorted(values)
    return {'n':len(xs),'median_us':statistics.median(xs),'p95_us':xs[math.ceil(.95*len(xs))-1],'max_us':xs[-1]} if xs else {'n':0}

def audit(d):
    issues=[]; summaries=[]; all_frames=[]; seen=set()
    def need(ok,reason):
        if not ok: issues.append(reason)
    def ledger(p):
        return p['cash']==80+p['revenue']-p['wholesale']+p['bonuses'] and p['stock']==p['purchases']-p['sales']
    def snapshot(p):
        return all(type(p[k]) is int and p[k]>=0 for k in METRICS)
    def equivalent(a,b):
        return set(a)==KEYS and set(b)==KEYS and a==b
    def ledger_save(p):
        return p['cash']==80+p['total_revenue']-p['total_wholesale']+p['total_goal_rewards']
    need(d['schema']==2 and d['duration_us_per_session']==DURATION and d['pass'] is True,'schema/duration/engine gate')
    sessions=d['sessions']; before=d['before_scene']; after=d['after_scene']; paths=d['dependency_probe_paths']
    need(len(sessions)==3,'session count'); need(len(paths)==len(set(paths)) and 'res://main.tscn' in paths,'dependency probe scope')
    def teardown(p):
        return snapshot(p) and p['nodes']==before['nodes'] and p['orphans']==before['orphans'] and set(p['cached_dependency_paths'])<=set(paths)
    need(snapshot(before) and before['orphans']==0 and teardown(after),'initial/final teardown')
    for i,s in enumerate(sessions,1):
        t=f'session {i}: '; dur=s['duration_us']; base=s['initial']; points=s['points']; end=s['end']; frames=s['sampled_frame_intervals_us']; trace=s['startup_orphan_trace']
        need(s['session']==i and dur>=DURATION and .9*dur<=s['focused_us']<=dur and s['invariants_pass'] is True and s['coverage_pass'] is True,t+'duration/focus/gates')
        need(len(trace)==5 and all(type(v) is int and v>=0 for v in trace) and trace[-1]==base['orphans']==0,t+'startup orphan trace')
        need(len(points)==41 and points[0]['phase']=='live_start' and points[0]['elapsed_us']==0 and all(p['phase']=='live_sample' for p in points[1:]) and all(j*15_000_000<=p['elapsed_us']<=dur for j,p in enumerate(points)),t+'checkpoint coverage')
        need(all(snapshot(p) and ledger(p) and p['account_ok'] is True and p['orphans']==0 for p in [base,*points,end]),t+'accounting/resource invariants')
        need(base['day']==1 and base['cash']==80 and all(base[k]==0 for k in ('stock','sales','visitors','revenue','wholesale','bonuses','ledger_days')),t+'fresh game')
        need(all(p['processing'] is True and p['physics_processing'] is True for p in points),t+'live processing')
        need(end['sales']>=1 and end['visitors']>=2 and s['reports_closed']>=1 and end['sales']<=end['visitors'],t+'natural business coverage')
        need(len(frames)==600 and all(type(v) is int and v>0 for v in frames) and s['rendered_frames']>=len(frames) and s['worst_frame_interval_us']>=max(frames,default=0),t+'frame samples')
        rr=s['releases']; ids={r['id'] for r in rr}
        need(len(rr)==len(ids) and not seen.intersection(ids) and all(r['released'] is True for r in rr),t+'instance release'); seen.update(ids)
        need(sum(r['role']=='customer' for r in rr)==s['natural_departures']+s['forced_cleanup']==end['visitors'],t+'visitor reconciliation')
        saves=s['save_checks']; need(len(saves)==11,t+'disk checkpoint count')
        for j,c in enumerate(saves):
            need(c['pass'] is True and c['wrote'] is True and c['write_us']>=0 and equivalent(c['expected'],c['disk']) and ledger_save(c['disk']),t+f'disk checkpoint {j+1}')
            need((j+1)*60_000_000<=c['elapsed_us']<=dur if j<10 else c['elapsed_us']==dur,t+f'disk checkpoint {j+1} schedule')
        restore=s['restore']; need(restore['applied'] is True and restore['pass'] is True and equivalent(restore['expected'],restore['actual']) and bool(saves) and restore['expected']==saves[-1]['disk'],t+'fresh scene restore')
        need(all(s[k] is True for k in ('first_scene_released','second_scene_released','isolated_save_cleaned','teardown_pass')),t+'scene/save cleanup')
        stages=[s[k] for k in ('after_unload','after_reload_unload','after_quiet_frames')]
        need(all(teardown(p) for p in stages) and s['settled']['orphans']==0,t+'scene teardown monitors')
        long=s['long_frames']; count=s['long_frame_count']; durations=[x['interval_us'] for x in long]
        need(0<=count<=s['rendered_frames'] and len(long)==min(count,100) and durations==sorted(durations,reverse=True) and all(100_000<=x['interval_us']<=s['worst_frame_interval_us'] and 0<x['elapsed_us']<=dur for x in long),t+'long-frame evidence')
        need((durations[0]==s['worst_frame_interval_us']) if durations else s['worst_frame_interval_us']<100_000,t+'worst frame reconciliation')
        all_frames.extend(frames); quiet=stages[-1]
        summaries.append({'session':i,'duration_us':dur,'visitors':end['visitors'],'sales':end['sales'],'releases':len(rr),'frame_samples':stats(frames),'long_frame_count':count,'worst_frames':long[:10],'save_write_us':stats([c['write_us'] for c in saves]),'teardown':stages,'retained_memory_bytes':quiet['memory_static_bytes']-before['memory_static_bytes'],'retained_resources':quiet['resources']-before['resources']})
    return {'pass':not issues,'issues':issues,'sessions':summaries,'frame_samples':stats(all_frames),'before_scene':before,'after_scene':after,'limits':'Godot static allocator metrics and bounded cache path probe, not RSS or complete resource census; no hardware or leak-free certification; long-frame correlation is not causation.'}

def main():
    p=argparse.ArgumentParser(); p.add_argument('archive'); p.add_argument('--out',required=True); a=p.parse_args()
    try:
        src=Path(a.archive)
        if zipfile.is_zipfile(src):
            with zipfile.ZipFile(src) as z:
                d=json.loads(z.read('runtime145_extended.json')); logs=[z.read(n).decode(errors='replace') for n in ('import.log','runtime.log')]
        else:
            d=json.loads(src.read_text(encoding='utf-8')); logs=[(src.parent/n).read_text(encoding='utf-8-sig',errors='replace') for n in ('import.log','runtime.log')]
        report=audit(d)
        if any(any(x in line for x in ('ERROR:','SCRIPT ERROR:','Parse Error:')) for log in logs for line in log.splitlines()): report['issues'].append('Godot error marker')
        if 'DEV 145 EXTENDED PROFILE: sessions=3 pass=true' not in logs[1]: report['issues'].append('missing runtime success marker')
        report['pass']=not report['issues']; report['source_sha256']=hashlib.sha256(src.read_bytes()).hexdigest()
    except (KeyError,ValueError,TypeError,IndexError,zipfile.BadZipFile,OSError) as e: report={'pass':False,'issues':[f'invalid/incomplete evidence: {e}']}
    Path(a.out).write_text(json.dumps(report,indent=2),encoding='utf-8'); print(json.dumps({'pass':report['pass'],'issues':report['issues']})); return 0 if report['pass'] else 2
if __name__=='__main__': sys.exit(main())
