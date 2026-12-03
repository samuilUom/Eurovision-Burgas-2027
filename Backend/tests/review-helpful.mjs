// Local PostgreSQL only. Run with Node and @electric-sql/pglite installed in the test workspace.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
const db = new PGlite();
const dir = new URL('../', import.meta.url);
const sql = name => readFileSync(new URL(name, dir), 'utf8');
await db.exec(`create role anon; create role authenticated; create role service_role bypassrls;
create schema auth; grant usage on schema auth,public to anon,authenticated,service_role;
create table auth.users(id uuid primary key, raw_user_meta_data jsonb default '{}'::jsonb);
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;`);
for (const name of ['setup.sql','category-places-and-transit.sql','restaurant-community.sql','review-helpful.sql']) await db.exec(sql(name));
const author='10000000-0000-4000-8000-000000000001', bob='10000000-0000-4000-8000-000000000002', carol='10000000-0000-4000-8000-000000000003';
const toiletID='20000000-0000-4000-8000-000000000001';
await db.query('insert into auth.users(id) values($1),($2),($3)',[author,bob,carol]);
const place=JSON.parse(sql('burgas-five-toilets.json'))[0];
await db.query('insert into public.toilets(id,created_by,payload) values($1,$2,$3)',[place.id,author,JSON.stringify(place)]);
await db.query('insert into public.reviews values($1,$2,$3,$4)',[toiletID,place.id,author,JSON.stringify({id:toiletID,toiletID:place.id,authorID:author,scores:{cleanliness:4},comment:'Test',photos:[],updatedAt:0})]);
async function as(role,user='') { await db.exec(`reset role; set role ${role};`); await db.query(`select set_config('request.jwt.claim.sub',$1,false)`,[user]); }
await as('authenticated',author);
const restaurant=(await db.query(`select * from public.register_restaurant('Test','Burgas',42.5,27.47,null)`)).rows[0].id;
const restaurantID=(await db.query(`select * from public.save_restaurant_review($1,4,'Test')`,[restaurant])).rows[0].id;
let checks=0;
function check(condition,label) { assert.ok(condition,label); checks++; }
async function rejects(query,args,label) { let failed=false; try { await db.query(query,args); } catch { failed=true; } check(failed,label); }
const setSQL='select * from public.set_review_helpful($1,$2,$3)';
const readSQL='select * from public.review_helpful_status($1,$2::uuid[])';
async function set(kind,id,value) { return (await db.query(setSQL,[kind,id,value])).rows[0]; }
async function read(kind,id) { return (await db.query(readSQL,[kind,[id]])).rows[0]; }
for (const [kind,id,table] of [['toilet',toiletID,'toilet_review_helpful'],['restaurant',restaurantID,'restaurant_review_helpful']]) {
  await as('anon');
  let result=await read(kind,id);
  check(Number(result.helpful_count)===0 && result.has_voted===false,'guest reads confirmed zero');
  await rejects(setSQL,[kind,id,true],'guest cannot vote');
  await rejects(`select * from public.${table}`,[],'voter identities are private');
  await as('authenticated',author);
  await rejects(setSQL,[kind,id,true],'author cannot vote for own review');
  await as('authenticated',bob);
  result=await set(kind,id,true);
  check(Number(result.helpful_count)===1 && result.has_voted,'first vote');
  result=await set(kind,id,true);
  check(Number(result.helpful_count)===1 && result.has_voted,'retry adds no duplicate');
  await rejects(`insert into public.${table} values($1,$2)`,[id,carol],'cannot impersonate voter via direct insert');
  await rejects(`delete from public.${table}`,[],'cannot erase other votes directly');
  await as('authenticated',carol);
  result=await read(kind,id);
  check(Number(result.helpful_count)===1 && !result.has_voted,'voted state is per viewer');
  result=await set(kind,id,true);
  check(Number(result.helpful_count)===2 && result.has_voted,'second voter counted');
  await as('authenticated',bob);
  result=await set(kind,id,false);
  check(Number(result.helpful_count)===1 && !result.has_voted,'unvote only removes own vote');
  result=await set(kind,id,false);
  check(Number(result.helpful_count)===1 && !result.has_voted,'unvote retry is idempotent');
  await as('anon');
  result=await read(kind,id);
  check(Number(result.helpful_count)===1 && !result.has_voted,'guest sees aggregate without viewer vote');
}
await as('authenticated',bob);
await rejects(setSQL,['google',restaurantID,true],'unsupported source rejected');
await rejects(setSQL,['restaurant',restaurantID,null],'null desired state rejected');
await rejects(setSQL,['restaurant',toiletID,true],'wrong kind does not find review');
await rejects(setSQL,['restaurant','99999999-9999-4999-8999-999999999999',true],'missing review rejected');
await rejects(readSQL,['toilet',Array(101).fill(toiletID)],'batch limit enforced on server');
await rejects(readSQL,['toilet',[null]],'null IDs rejected');
check((await db.query(readSQL,['toilet',[]])).rows.length===0,'empty batch accepted');
check((await db.query(readSQL,['toilet',[toiletID,toiletID]])).rows.length===1,'duplicates return one receipt');
await db.exec('reset role');
await db.exec(sql('review-helpful.sql'));
check(Number((await read('toilet',toiletID)).helpful_count)===1,'migration rerun preserves votes');
check(Number((await read('restaurant',restaurantID)).helpful_count)===1,'migration rerun preserves restaurant votes');
await db.query('delete from auth.users where id=$1',[carol]);
check(Number((await read('toilet',toiletID)).helpful_count)===0,'deleted user votes cascade');
check(Number((await read('restaurant',restaurantID)).helpful_count)===0,'deleted user restaurant votes cascade');
await as('authenticated',bob);
await set('toilet',toiletID,true); await set('restaurant',restaurantID,true);
await db.exec('reset role');
await db.query('delete from public.toilets where id=$1',[place.id]);
await db.query('delete from public.city_places where id=$1',[restaurant]);
for (const table of ['toilet_review_helpful','restaurant_review_helpful']) {
  check(Number((await db.query(`select count(*) n from public.${table}`)).rows[0].n)===0,'parent deletion cascades');
}
check((await db.query(readSQL,['toilet',[toiletID]])).rows.length===0,'deleted reviews omitted from reads');
console.log(`${checks} Helpful PostgreSQL checks passed; no remote database accessed.`);
await db.close();
