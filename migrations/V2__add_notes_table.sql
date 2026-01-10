--
-- Migration V2: Add notes table
-- Purpose: Stores free-form notes created by Homeowners and Home Experts
--

--
-- Name: enforce_single_note_owner(); Type: FUNCTION; Schema: public
--

CREATE FUNCTION public.enforce_single_note_owner() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF (NEW.home_id IS NOT NULL)::int + (NEW.home_item_id IS NOT NULL)::int <> 1 THEN
    RAISE EXCEPTION 'Exactly one of home_id or home_item_id must be set on notes';
  END IF;
  RETURN NEW;
END;
$$;

--
-- Name: notes; Type: TABLE; Schema: public
--

CREATE TABLE public.notes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    home_id uuid,
    home_item_id uuid,
    title text,
    body text NOT NULL,
    note_type text DEFAULT 'general'::text NOT NULL,
    is_pinned boolean DEFAULT false NOT NULL,
    author_id uuid NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_by uuid,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    deleted_at timestamp without time zone
);

--
-- Name: notes notes_pkey; Type: CONSTRAINT; Schema: public
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_pkey PRIMARY KEY (id);

--
-- Name: idx_notes_home_id; Type: INDEX; Schema: public
--

CREATE INDEX idx_notes_home_id ON public.notes USING btree (home_id) WHERE (deleted_at IS NULL);

--
-- Name: idx_notes_home_item_id; Type: INDEX; Schema: public
--

CREATE INDEX idx_notes_home_item_id ON public.notes USING btree (home_item_id) WHERE (deleted_at IS NULL);

--
-- Name: idx_notes_author_id; Type: INDEX; Schema: public
--

CREATE INDEX idx_notes_author_id ON public.notes USING btree (author_id);

--
-- Name: idx_notes_pinned; Type: INDEX; Schema: public
--

CREATE INDEX idx_notes_pinned ON public.notes USING btree (is_pinned) WHERE (is_pinned = true AND deleted_at IS NULL);

--
-- Name: notes notes_single_owner_check; Type: TRIGGER; Schema: public
--

CREATE TRIGGER notes_single_owner_check
    BEFORE INSERT OR UPDATE ON public.notes
    FOR EACH ROW
    EXECUTE FUNCTION public.enforce_single_note_owner();

--
-- Name: notes notes_home_id_fkey; Type: FK CONSTRAINT; Schema: public
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_home_id_fkey FOREIGN KEY (home_id) REFERENCES public.homes(id) ON DELETE CASCADE;

--
-- Name: notes notes_home_item_id_fkey; Type: FK CONSTRAINT; Schema: public
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_home_item_id_fkey FOREIGN KEY (home_item_id) REFERENCES public.home_items(id) ON DELETE CASCADE;

--
-- Name: notes notes_author_id_fkey; Type: FK CONSTRAINT; Schema: public
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.users(id);

--
-- Name: notes notes_created_by_fkey; Type: FK CONSTRAINT; Schema: public
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);

--
-- Name: notes notes_updated_by_fkey; Type: FK CONSTRAINT; Schema: public
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(id);
