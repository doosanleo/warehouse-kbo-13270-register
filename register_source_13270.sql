-- =====================================================================
-- Game 13270 P2 pilot — owner source-registration one-shot.
-- ChatGPT ruling 2026-12-18: registration + staging PROCEED for
-- the game-scoped partial unit (dataset key
-- kbo_partial_pilot_game_13270_v1), subject to the fresh-snapshot
-- rebuild and the production drill, both passed 2026-12-18.
--
-- Why this step exists: the rev8 loader anchors at L0 on exactly
-- one imports.source_file row whose content hash is the night
-- manifest (runs/nightly-2026-11-18/run.json, sha256
-- 9b8194ef...) and whose notes carry the dataset key, the spec
-- pin and the staged set digest. Production registration is an
-- owner one-shot under its own gate (the K1 pattern; the Nov 16
-- pilot's register_run.sql is the shape precedent). The pilot
-- drill's seed rehearsed this row inside the drill cluster.
-- The loader's production selftest on 2026-12-19 stopped at L0
-- with "source registration lookup returned 0 rows" because this
-- step had not been run; nothing was written by that stop.
--
-- This script creates ONLY the source_file row. It creates NO
-- import run (the lane loader registers the run itself on its
-- fresh path, exactly as the production drill rehearsed:
-- L1_RUN_REGISTERED), NO staging rows, NO evidence, NO
-- promotion.
--
-- Fail-closed guards (any one aborts the whole transaction):
--   * the leo_kbo_backfill provider (…0008) is absent or altered;
--   * the night's manifest hash is already registered;
--   * a run already exists for the pilot dataset key;
--   * a promotion row already exists for the pilot key.
-- Pins below come from the production rebuild's registration
-- record (production-load/rebuild/registration_13270.json) and
-- were re-verified against the live source files on 2026-12-19.
-- =====================================================================
BEGIN;

DO $body$
DECLARE n int;
BEGIN
  -- provider …0008 must be exactly the K1-seeded row
  SELECT count(*) INTO n FROM core.source_provider
   WHERE provider_id = 'b0000000-0000-4000-8000-000000000008'
     AND provider_key = 'leo_kbo_backfill'
     AND publication_allowed = false;
  IF n <> 1 THEN
    RAISE EXCEPTION 'REGISTER_SOURCE_REFUSAL provider leo_kbo_backfill (…0008) absent or altered (count %)', n;
  END IF;
  -- the night's manifest must not be registered yet (the
  -- loader's L0 requires exactly one such source row)
  SELECT count(*) INTO n FROM imports.source_file
   WHERE content_hash_sha256 = '9b8194efadfbe3ff80bbe43f680aadf26490f33efda79ef3223e7be84482c903';
  IF n > 0 THEN
    RAISE EXCEPTION 'REGISTER_SOURCE_REFUSAL the nightly-2026-11-18 manifest is already registered (count %)', n;
  END IF;
  -- no run may exist for the pilot dataset key, in any status
  SELECT count(*) INTO n FROM imports.import_run ir
   JOIN imports.source_file sf
     ON sf.source_file_id = ir.source_file_id
   WHERE sf.notes->>'dataset_key' = 'kbo_partial_pilot_game_13270_v1';
  IF n > 0 THEN
    RAISE EXCEPTION 'REGISTER_SOURCE_REFUSAL a run already exists for dataset key kbo_partial_pilot_game_13270_v1 (count %)', n;
  END IF;
  -- no promotion row may exist for the pilot key
  SELECT count(*) INTO n FROM imports.dataset_promotion
   WHERE dataset_key = 'kbo_partial_pilot_game_13270_v1';
  IF n > 0 THEN
    RAISE EXCEPTION 'REGISTER_SOURCE_REFUSAL a promotion row already exists for the pilot dataset key (count %)', n;
  END IF;
END
$body$;

-- Source registration for the night. run.json is the manifest
-- of record AND the night's validation manifest; the artifact
-- hash set, the dataset key, the spec pin and the staged set
-- digest ride in notes — the loader cross-checks dataset key,
-- spec hash and digest against the payload at L0.
INSERT INTO imports.source_file
  (source_file_id, provider_id, league, file_name, content_hash_sha256,
   byte_size, handoff_manifest_ref, validation_manifest_hash,
   origin_kind, data_class, registered_at_utc, registered_by, notes)
VALUES
  (gen_random_uuid(),
   'b0000000-0000-4000-8000-000000000008', 'KBO',
   'runs/nightly-2026-11-18/run.json',
   '9b8194efadfbe3ff80bbe43f680aadf26490f33efda79ef3223e7be84482c903',
   6852,
   'KBO Backfill Project formal source handoff 2026-11-21 (nightly-2026-11-18); game-scoped partial manifest kbo_partial_batch_manifest_v1_13270.json issued 2026-12-18 under Leo approval',
   '9b8194efadfbe3ff80bbe43f680aadf26490f33efda79ef3223e7be84482c903',
   'nightly_backfill', 'real_shadow', now(),
   'DATA RAILWAY (13270 source registration one-shot; ChatGPT ruling 2026-12-18)',
   $json${"dataset_key":"kbo_partial_pilot_game_13270_v1","research_only":true,"research_eligible":false,"restriction":"Research-only: no betting application, no prediction-engine connection, no redistribution (MyKBO Terms §6).","origin":"kbo_backfill_nightly_artifacts","night":"nightly-2026-11-18","games_mykbo_ids":[13270],"counts":{"hitters":20,"pitchers":8,"rows":28,"identities":28},"mapping_spec":{"name":"kbo_backfill","version":"v2","sha256":"2a41cc5db397e96c259780cf909befa34b9e5967cf699c1a89f3b1afb1cdbbcd"},"staged_set_digest":"2347fd2199d0af0a07a4b9080d8ac30a5a797c412fe08ffa5c8c378133499d2b","artifact_hashes":{"run.json":"9b8194efadfbe3ff80bbe43f680aadf26490f33efda79ef3223e7be84482c903","raw_13270.md":"2c7274ce0f7a6a235a1a78544cacacd879561b0dd66ef7ad7badef0dc0466913","staged_hitters_13270.csv":"9092a643f4760754ba742b9d1e83bc68af97422def12ef6f69e32c9ae2ca7695","staged_pitchers_13270.csv":"d2128bc55dfbad85176f82395537daac3e41adf1aa093328ec8194f55a635bcd","staged_new_hitters_13270.csv":"1c5059889dfe1d35b45b60f2dbf2a99f3db6b44bbf5dabae585e10dc3e8df6f9","staged_new_pitchers_13270.csv":"d2128bc55dfbad85176f82395537daac3e41adf1aa093328ec8194f55a635bcd","staged_new_hitters_13270.csv.summary.json":"68eb8e7ca3aa8c2ea824269408a77509931608195b95fe4f67540f00c249ea76","harness_13270.log":"4c4a0cd263a16e9bdd6ec46bea3b45666f0fea2404b00eeaade28b2c50f8ea44","partial_manifest:kbo_partial_batch_manifest_v1_13270.json":"248c5968a1074c172f81f1bd74262ad4cf1c064d30890cff6ed1472bd94f666e"},"partial_gate":"game-scoped partial unit under the ChatGPT ruling 2026-12-18: 28 staged-new records staged; 2 verified-existing records and 2 extra cells declared by identity key, not staged; 0 exclusions; the batch is flagged partial and is never a complete night","dispute_gate":"zero_overlap_rechecked_2026-12-19","authorization":"ChatGPT ruling 2026-12-18 — 13270 registration + staging PROCEED (fresh-snapshot rebuild + production drill passed); staging only, no promotion, no daily cadence"}$json$::jsonb);

-- Post-checks (inside the transaction; any failure aborts).
DO $body$
DECLARE n int;
BEGIN
  SELECT count(*) INTO n FROM imports.source_file
   WHERE content_hash_sha256 = '9b8194efadfbe3ff80bbe43f680aadf26490f33efda79ef3223e7be84482c903'
     AND origin_kind = 'nightly_backfill' AND data_class = 'real_shadow'
     AND notes->>'dataset_key' = 'kbo_partial_pilot_game_13270_v1'
     AND notes->'mapping_spec'->>'sha256' = '2a41cc5db397e96c259780cf909befa34b9e5967cf699c1a89f3b1afb1cdbbcd'
     AND notes->>'staged_set_digest' = '2347fd2199d0af0a07a4b9080d8ac30a5a797c412fe08ffa5c8c378133499d2b';
  IF n <> 1 THEN RAISE EXCEPTION 'REGISTER_SOURCE_POSTCHECK_FAIL source_file count %', n; END IF;
  SELECT count(*) INTO n FROM imports.import_run ir
   JOIN imports.source_file sf
     ON sf.source_file_id = ir.source_file_id
   WHERE sf.notes->>'dataset_key' = 'kbo_partial_pilot_game_13270_v1';
  IF n <> 0 THEN RAISE EXCEPTION 'REGISTER_SOURCE_POSTCHECK_FAIL import runs exist for the pilot key: %', n; END IF;
  SELECT count(*) INTO n FROM imports.dataset_promotion
   WHERE dataset_key = 'kbo_partial_pilot_game_13270_v1';
  IF n <> 0 THEN RAISE EXCEPTION 'REGISTER_SOURCE_POSTCHECK_FAIL promotion rows exist for the pilot key: %', n; END IF;
END
$body$;

SELECT 'SOURCE_FILE_ID ' || source_file_id
  FROM imports.source_file
 WHERE content_hash_sha256 = '9b8194efadfbe3ff80bbe43f680aadf26490f33efda79ef3223e7be84482c903';
SELECT 'REGISTER_SOURCE_DONE';

COMMIT;
