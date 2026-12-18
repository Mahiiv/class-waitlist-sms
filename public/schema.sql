-- PostgreSQL. The class row serializes capacity changes and dispatch.
BEGIN;
CREATE TABLE classes (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title varchar(100) NOT NULL CHECK (btrim(title) <> '' AND title !~ '[<>[:cntrl:]]'),
  starts_at timestamptz NOT NULL,
  capacity integer NOT NULL CHECK (capacity > 0),
  booked integer NOT NULL DEFAULT 0 CHECK (booked BETWEEN 0 AND capacity)
);

CREATE TABLE entries (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  class_id integer NOT NULL REFERENCES classes(id),
  phone varchar(16) NOT NULL CHECK (phone ~ '^[+][1-9][0-9]{7,14}$'),
  consented_at timestamptz NOT NULL,
  joined_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  state text NOT NULL DEFAULT 'waiting' CHECK (state IN
    ('waiting','offered','accepted','expired','failed','left')),
  CHECK (consented_at <= joined_at)
);
CREATE UNIQUE INDEX one_active ON entries(class_id, phone)
  WHERE state IN ('waiting','offered','accepted');
CREATE INDEX fifo ON entries(class_id,joined_at,id) WHERE state='waiting';

CREATE TABLE jobs (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  entry_id integer NOT NULL UNIQUE REFERENCES entries(id),
  state text NOT NULL DEFAULT 'queued' CHECK (state IN
    ('queued','retry','sent','dead','cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  due_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL,
  mock_sid text UNIQUE,
  CHECK (expires_at > created_at AND due_at >= created_at),
  CHECK ((state='sent') = (mock_sid IS NOT NULL))
);
CREATE INDEX due_jobs ON jobs(due_at,id) WHERE state IN ('queued','retry');

CREATE TABLE attempts (
  job_id integer NOT NULL REFERENCES jobs(id),
  attempt_no smallint NOT NULL CHECK (attempt_no BETWEEN 1 AND 3),
  tried_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  outcome text NOT NULL CHECK (outcome IN ('sent','temporary','permanent')),
  PRIMARY KEY(job_id,attempt_no)
);
CREATE UNIQUE INDEX one_success ON attempts(job_id) WHERE outcome='sent';

-- Replay only redacted response bodies. Actor comes from authenticated staff identity.
CREATE TABLE receipts (
  actor_id uuid NOT NULL,
  request_key uuid NOT NULL,
  request_mac char(64) NOT NULL,
  status smallint NOT NULL CHECK (status BETWEEN 200 AND 299),
  response jsonb NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY(actor_id,request_key)
);
CREATE INDEX receipt_age ON receipts(recorded_at);
COMMIT;
