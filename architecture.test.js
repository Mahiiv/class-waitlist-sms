import { readFileSync } from 'node:fs'
import { test, expect } from 'vitest'
import { PGlite } from '@electric-sql/pglite'
import Parser from '@apidevtools/swagger-parser'

test('API resolves all references and requires replay protection on writes', async () => {
  const spec = await Parser.validate('public/openapi.json')
  expect(Object.keys(spec.paths)).toHaveLength(6)
  for (const route of Object.values(spec.paths)) {
    if (route.post) expect(route.post.parameters.map(p=>p.name)).toContain('Idempotency-Key')
  }
})

test('Postgres rejects bad data and duplicate jobs but permits rejoining', async () => {
  const ddl = readFileSync('public/schema.sql','utf8')
  const db = new PGlite()
  try {
    await db.exec(ddl)
    const create = n => db.exec("INSERT INTO classes(title,starts_at,capacity) VALUES ('Yoga',now()+interval '1 day',"+n+")")
    await create(1)
    await expect(create(0)).rejects.toMatchObject({code:'23514'})
    const join = phone => db.query('INSERT INTO entries(class_id,phone,consented_at) VALUES (1,$1,now())',[phone])
    const fixture = '+12025550100'
    await join(fixture)
    await expect(join('bad')).rejects.toMatchObject({code:'23514'})
    await expect(join(fixture)).rejects.toMatchObject({code:'23505'})
    const job = () => db.exec("INSERT INTO jobs(entry_id,expires_at) VALUES(1,now()+interval '10 minutes')")
    await job()
    await expect(job()).rejects.toMatchObject({code:'23505'})
    await db.exec("UPDATE jobs SET state='cancelled'; UPDATE entries SET state='left'")
    await join(fixture)
  } finally { await db.close() }
}, 30000)

test('review checklist covers future browser gates', () => {
  const plan = readFileSync('public/acceptance.md','utf8')
  for (const label of ['No data found','3G','aria-invalid','100/100','[Analytics]','XSS','keyboard','FIFO']) expect(plan).toContain(label)
})
