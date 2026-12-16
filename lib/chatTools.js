// Allowlisted read-only queries. No arbitrary SQL and no service-role key.
const tables={
 drones:['drone_id model serial_number drone_type status purchase_date purchase_price total_flight_hours'],
 users:['user_id full_name role created_at'],
 locations:['location_id name province latitude longitude'],
 missions:['mission_id title mission_type location_id planned_start planned_end status created_by',{location:['locations','location_id'],creator:['users','created_by']}],
 flight_logs:['flight_log_id mission_id drone_id pilot_id takeoff_time landing_time flight_duration_min distance_km max_altitude_m battery_used_pct notes',{mission:['missions','mission_id'],drone:['drones','drone_id'],pilot:['users','pilot_id']}],
 flight_incidents:['incident_id flight_log_id severity description occurred_at',{flight:['flight_logs','flight_log_id']}],
 pilot_licenses:['license_id user_id license_number license_class issued_date expiry_date status',{pilot:['users','user_id']}],
 pilot_trainings:['training_id user_id course_name completed_date training_hours score',{pilot:['users','user_id']}],
 bookings:['booking_id drone_id user_id mission_id start_time end_time purpose status',{drone:['drones','drone_id'],pilot:['users','user_id'],mission:['missions','mission_id']}],
 maintenance_types:['maint_type_id type_name category interval_hours interval_days est_cost'],
 maintenance_schedules:['schedule_id drone_id maint_type_id due_date due_flight_hours is_done',{drone:['drones','drone_id'],type:['maintenance_types','maint_type_id']}],
 maintenance_records:['record_id drone_id maint_type_id mechanic_id schedule_id start_date end_date status labor_cost description',{drone:['drones','drone_id'],type:['maintenance_types','maint_type_id'],mechanic:['users','mechanic_id']}],
 suppliers:['supplier_id supplier_name province'],
 spare_parts:['part_id part_name part_code category supplier_id unit_price stock_qty reorder_level',{supplier:['suppliers','supplier_id']}],
 part_transactions:['txn_id part_id record_id txn_type quantity txn_date unit_cost note',{part:['spare_parts','part_id'],record:['maintenance_records','record_id']}],
 v_mission_flight_summary:['mission_id title mission_type status location_name province flights total_minutes total_km'],
 v_incident_detail:['incident_id severity occurred_at description mission_title drone_model pilot_name'],
 v_license_expiring:['license_id full_name license_number license_class expiry_date days_left status'],
 v_booking_detail:['booking_id model serial_number booked_by start_time end_time hours purpose status'],
 v_overdue_maintenance:['schedule_id drone_id model serial_number type_name category due_date days_overdue'],
 v_low_stock_parts:['part_id part_code part_name category stock_qty reorder_level shortage unit_price supplier_name'],
 v_drone_maintenance_cost:['drone_id model jobs labor_total parts_total total_cost']
}
const own=(o,k)=>Object.prototype.hasOwnProperty.call(o,k)
const fields=t=>tables[t][0].split(' ')
const day=v=>new Date(Date.parse(v)+7*3600000).toISOString().slice(0,10)
const today=()=>day(new Date().toISOString())
const derived={
 spare_parts:{stock_value:r=>r.stock_qty*r.unit_price,shortage:r=>Math.max(0,r.reorder_level-r.stock_qty)},
 part_transactions:{transaction_value:r=>r.unit_cost==null?null:r.quantity*r.unit_cost},
 maintenance_records:{repair_days:r=>r.end_date&&r.start_date?(Date.parse(r.end_date)-Date.parse(r.start_date))/86400000:null},
 bookings:{booking_hours:r=>(Date.parse(r.end_time)-Date.parse(r.start_time))/3600000},
 pilot_licenses:{days_left:r=>(Date.parse(r.expiry_date)-Date.parse(today()))/86400000},
 maintenance_schedules:{days_overdue:r=>(Date.parse(today())-Date.parse(r.due_date))/86400000}
}
const allFields=(t,d=0)=>[...fields(t),...Object.keys(derived[t]||{}),...(d<3?Object.entries(tables[t][1]||{}).flatMap(([a,[target]])=>allFields(target,d+1).map(f=>a+'.'+f)):[])]
const str=description=>({type:'STRING',description})
const arr=items=>({type:'ARRAY',items})
const obj=(properties,required=[])=>({type:'OBJECT',properties,required})
const field=str('Allowed schema column or dot path e.g. pilot.full_name')
const filterOps=['eq','ne','gt','gte','lt','lte','contains','is_null','not_null']
const metricOps=['count','count_distinct','sum','avg','min','max']
const dateFields=['created_at','purchase_date','planned_start','planned_end','takeoff_time','landing_time','occurred_at','issued_date','expiry_date','completed_date','start_time','end_time','due_date','start_date','end_date','txn_date']
const isDate=f=>dateFields.includes(f.split('.').at(-1))
export const toolDeclarations=[{name:'query_fleet',description:'Query fleet tables and views. Read only. Filter, join, count, group, sum, average, min, max and rank. Aggregates calculated before output limit.',parameters:obj({
 dataset:{type:'STRING',enum:Object.keys(tables)},select:arr(field),
 filters:arr(obj({field,op:{type:'STRING',enum:filterOps},value:str('String value e.g. 5000, true, 2026-01-01. AND filters; omit value for null checks.')},['field','op'])),
 group_by:arr(field),date_group:obj({field,period:{type:'STRING',enum:['day','month','year']}},['field','period']),
 metrics:arr(obj({op:{type:'STRING',enum:metricOps},field,alias:str('Unique English result name; omit field for count all')},['op','alias'])),
 sort_by:str('Field or metric alias'),descending:{type:'BOOLEAN'},limit:{type:'INTEGER',description:'1-100 display rows, not aggregate input limit'}
},['dataset'])}]
export const schemaGuide=Object.keys(tables).map(t=>t+': '+fields(t).concat(Object.keys(derived[t]||{})).join(', ')+Object.entries(tables[t][1]||{}).map(([a,[r]])=>'; '+a+'. -> '+r).join('')).join('\n')
const numeric=v=>typeof v==='number'&&Number.isFinite(v)||typeof v==='string'&&v.trim()!==''&&Number.isFinite(Number(v))
function compare(a,b,f=''){
 if(isDate(f)){
  const dateOnly=x=>typeof x==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(x)
  if(dateOnly(a)||dateOnly(b)){a=dateOnly(a)?a:day(a);b=dateOnly(b)?b:day(b)}
  else{a=Date.parse(a);b=Date.parse(b)}
 }
 if(numeric(a)&&numeric(b))return Number(a)-Number(b)
 if(typeof a==='boolean'&&['true','false'].includes(String(b)))return Number(a)-Number(String(b)==='true')
 return String(a).localeCompare(String(b),'th',{sensitivity:'base'})
}
function matches(r,f){
 const x=r[f.field],v=f.value
 if(f.op==='is_null')return x==null
 if(f.op==='not_null')return x!=null
 if(x==null)return false
 if(f.op==='contains')return String(x).toLowerCase().includes(String(v).toLowerCase())
 const c=compare(x,v,f.field)
 return ({eq:c===0,ne:c!==0,gt:c>0,gte:c>=0,lt:c<0,lte:c<=0})[f.op]
}
function aggregate(rows,m){
 if(m.op==='count'&&!m.field)return rows.length
 const vals=rows.map(r=>r[m.field]).filter(v=>v!=null)
 if(m.op==='count')return vals.length
 if(m.op==='count_distinct')return new Set(vals).size
 if(!vals.length)return null
 if(m.op==='min'||m.op==='max')return vals.reduce((a,b)=>(m.op==='min'?compare(a,b,m.field)<=0:compare(a,b,m.field)>=0)?a:b)
 if(!vals.every(numeric))throw Error('sum/avg requires numbers')
 const sum=vals.reduce((s,v)=>s+Number(v),0)
 return Math.round((m.op==='avg'?sum/vals.length:sum)*1e6)/1e6
}
export async function runTool(supabase,name,args={}){
 if(name!=='query_fleet')throw Error('Unknown tool')
 const a=args||{},t=a.dataset
 if(!own(tables,t))throw Error('Unknown dataset')
 const allowed=new Set(allFields(t)),check=f=>{if(!allowed.has(f))throw Error('Invalid/restricted field: '+f)}
 const select=a.select||[],filters=a.filters||[],groups=a.group_by||[],metrics=a.metrics||[],dg=a.date_group
 if(!Array.isArray(select)||!Array.isArray(filters)||!Array.isArray(groups)||!Array.isArray(metrics)||select.length>20||filters.length>20||groups.length>5||metrics.length>10)throw Error('Invalid query parameters')
 select.forEach(check);groups.forEach(check)
 filters.forEach(f=>{check(f.field);if(!filterOps.includes(f.op)||(!['is_null','not_null'].includes(f.op)&&typeof f.value!=='string'))throw Error('Invalid filter')})
 const aliases=new Set(groups)
 if(dg){check(dg.field);if(!isDate(dg.field)||!['day','month','year'].includes(dg.period)||aliases.has('period'))throw Error('Invalid date group');aliases.add('period')}
 for(const m of metrics){if(!metricOps.includes(m.op)||typeof m.alias!=='string'||!(/^[a-zA-Z][a-zA-Z0-9_]{0,39}$/).test(m.alias)||aliases.has(m.alias)||['constructor','prototype'].includes(m.alias))throw Error('Invalid metric');if(m.field)check(m.field);else if(m.op!=='count')throw Error('Metric field required');aliases.add(m.alias)}
 if((groups.length||dg)&&!metrics.length)throw Error('Group requires metrics')
 if(a.sort_by){if(metrics.length&&!aliases.has(a.sort_by))throw Error('Invalid sort alias');if(!metrics.length)check(a.sort_by)}
 const needed=new Set([...select,...filters.map(f=>f.field),...groups,...metrics.map(m=>m.field).filter(Boolean),...(dg?[dg.field]:[]),...(!metrics.length&&a.sort_by?[a.sort_by]:[])])
 const cache=new Map(),PAGE=100,MAX_SCAN=3000
 async function load(table){
  if(!cache.has(table))cache.set(table,(async()=>{
   const out=[]
   for(let start=0;start<=MAX_SCAN;start+=PAGE){
    const {data,error}=await supabase.from(table).select(fields(table).join(',')).order(fields(table)[0]).range(start,start+PAGE-1)
    if(error)throw Error(error.message)
    out.push(...(data||[]))
    if(out.length>MAX_SCAN)throw Error('Table exceeds 3000 rows; use database reports for larger datasets')
    if((data||[]).length<PAGE)break
   }
   return out
  })())
  return cache.get(table)
 }
 async function flatten(table,requested,depth=0){
  const rows=(await load(table)).map(r=>({...r}))
  for(const r of rows)for(const [f,fn] of Object.entries(derived[table]||{}))if(requested.has(f))r[f]=fn(r)
  if(depth<3)for(const [alias,[target,fk]] of Object.entries(tables[table][1]||{})){
   const sub=[...requested].filter(f=>f.startsWith(alias+'.')).map(f=>f.slice(alias.length+1))
   if(!sub.length)continue
   const related=await flatten(target,new Set(sub),depth+1)
   const byId=new Map(related.map(r=>[String(r[fields(target)[0]]),r]))
   for(const r of rows){const match=byId.get(String(r[fk]));for(const f of sub)r[alias+'.'+f]=match?.[f]??null}
  }
  return rows
 }
 const matched=(await flatten(t,needed)).filter(r=>filters.every(f=>matches(r,f)))
 let rows
 if(metrics.length){
  const buckets=new Map()
  if(!groups.length&&!dg)buckets.set('[]',{key:{},rows:[]})
  for(const r of matched){
   const key=Object.fromEntries(groups.map(f=>[f,r[f]??null]))
   if(dg){const v=r[dg.field];key.period=v==null?null:(String(v).length===10?String(v):day(v)).slice(0,{day:10,month:7,year:4}[dg.period])}
   const k=JSON.stringify(Object.values(key))
   if(!buckets.has(k))buckets.set(k,{key,rows:[]})
   buckets.get(k).rows.push(r)
  }
  rows=[...buckets.values()].map(b=>({...b.key,...Object.fromEntries(metrics.map(m=>[m.alias,aggregate(b.rows,m)]))}))
 }else rows=matched
 if(a.sort_by){const f=a.sort_by;rows.sort((x,y)=>x[f]==null?(y[f]==null?0:1):y[f]==null?-1:compare(x[f],y[f],metrics.length?'':f)*(a.descending?-1:1))}
 const limit=Math.min(100,Math.max(1,Number.isInteger(a.limit)?a.limit:30)),resultCount=rows.length
 rows=rows.slice(0,limit)
 if(!metrics.length)rows=rows.map(r=>Object.fromEntries((select.length?select:fields(t)).map(f=>[f,r[f]??null])))
 return {source:t+' (read-only SELECT + joins/aggregation)',rows,matched_count:matched.length,result_count:resultCount,truncated:resultCount>limit}
}
