-- Baseline installations may already have these defaults and actions.
DO $migration$
DECLARE
    child text;
    fk_name text;
    update_action "char";
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_attrdef d
        JOIN pg_attribute a ON a.attrelid = d.adrelid AND a.attnum = d.adnum
        WHERE d.adrelid = 'public.photos'::regclass
          AND a.attname = 'id'
          AND pg_get_expr(d.adbin, d.adrelid) = 'gen_random_uuid()'
    ) THEN
        ALTER TABLE public.photos ALTER COLUMN id SET DEFAULT pg_catalog.gen_random_uuid();
    END IF;

    FOREACH child IN ARRAY ARRAY['home_owners', 'photos'] LOOP
        fk_name := child || '_home_id_fkey';

        -- Only replace the expected single-column link to homes.id.
        SELECT c.confupdtype INTO STRICT update_action
        FROM pg_constraint c
        JOIN pg_attribute src ON src.attrelid = c.conrelid
            AND c.conkey = ARRAY[src.attnum] AND src.attname = 'home_id'
        JOIN pg_attribute dst ON dst.attrelid = c.confrelid
            AND c.confkey = ARRAY[dst.attnum] AND dst.attname = 'id'
        WHERE c.conrelid = ('public.' || child)::regclass
          AND c.conname = fk_name
          AND c.contype = 'f'
          AND c.confrelid = 'public.homes'::regclass
          AND c.confdeltype = 'c';

        IF update_action = 'a' THEN
            EXECUTE format(
                'ALTER TABLE public.%I DROP CONSTRAINT %I,
                 ADD CONSTRAINT %I FOREIGN KEY (home_id)
                 REFERENCES public.homes(id) ON UPDATE CASCADE ON DELETE CASCADE',
                child, fk_name, fk_name
            );
        ELSIF update_action <> 'c' THEN
            RAISE EXCEPTION 'Unexpected update action for %', fk_name;
        END IF;
    END LOOP;
END;
$migration$;
