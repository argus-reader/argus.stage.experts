


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE OR REPLACE FUNCTION "public"."generate_reader_id"() RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  next_num INT;
  new_id TEXT;
BEGIN
  UPDATE reader_counter 
  SET last_number = last_number + 1 
  WHERE id = 1
  RETURNING last_number INTO next_num;
  new_id := 'ARGUS' || LPAD(next_num::TEXT, 3, '0');
  RETURN new_id;
END;
$$;


ALTER FUNCTION "public"."generate_reader_id"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."approved_emails" (
    "email" "text" NOT NULL,
    "reader_id" "text",
    "added_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."approved_emails" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."rando_arm" (
    "reader_id" "text",
    "crossover_arm" "text"
);


ALTER TABLE "public"."rando_arm" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."rando_case_order" (
    "reader_id" "text",
    "session" "text",
    "case_id" "text",
    "presentation_order" integer
);


ALTER TABLE "public"."rando_case_order" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."reader_counter" (
    "id" integer DEFAULT 1 NOT NULL,
    "last_number" integer DEFAULT 0
);


ALTER TABLE "public"."reader_counter" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."reader_registry" (
    "id" bigint NOT NULL,
    "reader_id" "text" NOT NULL,
    "email" "text" NOT NULL,
    "registered_at" timestamp with time zone DEFAULT "now"(),
    "crossover_arm" "text"
);


ALTER TABLE "public"."reader_registry" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."reader_registry_id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."reader_registry_id_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."reader_registry_id_seq" OWNED BY "public"."reader_registry"."id";



CREATE TABLE IF NOT EXISTS "public"."responses" (
    "id" bigint NOT NULL,
    "reader_id" "text",
    "session" "text",
    "case_id" "text",
    "structural_score" integer,
    "likelihood_score" integer,
    "vf_test_ordered" boolean,
    "timestamp_submitted" "text",
    "timestamp_case_start" "text",
    "timestamp_session_start" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "user_id" "uuid"
);


ALTER TABLE "public"."responses" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."responses_id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."responses_id_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."responses_id_seq" OWNED BY "public"."responses"."id";



CREATE TABLE IF NOT EXISTS "public"."survey_responses" (
    "id" bigint NOT NULL,
    "reader_id" "text",
    "user_id" "uuid",
    "age_band" "text",
    "gender" "text",
    "years_experience" "text",
    "glaucoma_expertise" "text",
    "timestamp_submitted" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "year_of_qualification" "text",
    "therapeutic_endorsement" "text"
);


ALTER TABLE "public"."survey_responses" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."survey_responses_id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."survey_responses_id_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."survey_responses_id_seq" OWNED BY "public"."survey_responses"."id";



ALTER TABLE ONLY "public"."reader_registry" ALTER COLUMN "id" SET DEFAULT "nextval"('"public"."reader_registry_id_seq"'::"regclass");



ALTER TABLE ONLY "public"."responses" ALTER COLUMN "id" SET DEFAULT "nextval"('"public"."responses_id_seq"'::"regclass");



ALTER TABLE ONLY "public"."survey_responses" ALTER COLUMN "id" SET DEFAULT "nextval"('"public"."survey_responses_id_seq"'::"regclass");



ALTER TABLE ONLY "public"."approved_emails"
    ADD CONSTRAINT "approved_emails_pkey" PRIMARY KEY ("email");



ALTER TABLE ONLY "public"."reader_counter"
    ADD CONSTRAINT "reader_counter_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."reader_registry"
    ADD CONSTRAINT "reader_registry_email_key" UNIQUE ("email");



ALTER TABLE ONLY "public"."reader_registry"
    ADD CONSTRAINT "reader_registry_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."reader_registry"
    ADD CONSTRAINT "reader_registry_reader_id_key" UNIQUE ("reader_id");



ALTER TABLE ONLY "public"."responses"
    ADD CONSTRAINT "responses_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."survey_responses"
    ADD CONSTRAINT "survey_responses_pkey" PRIMARY KEY ("id");



CREATE POLICY "Allow anon read counter" ON "public"."reader_counter" FOR SELECT USING (true);



CREATE POLICY "Allow anon select on registry" ON "public"."reader_registry" FOR SELECT USING (true);



CREATE POLICY "Allow anon update counter" ON "public"."reader_counter" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Allow public read of approved emails" ON "public"."approved_emails" FOR SELECT USING (true);



CREATE POLICY "Allow registry insert" ON "public"."reader_registry" FOR INSERT WITH CHECK (true);



CREATE POLICY "Allow select registry" ON "public"."reader_registry" FOR SELECT USING (true);



CREATE POLICY "Allow update approved emails" ON "public"."approved_emails" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Authenticated insert own survey" ON "public"."survey_responses" FOR INSERT TO "authenticated" WITH CHECK ((( SELECT "auth"."uid"() AS "uid") = "user_id"));



CREATE POLICY "Authenticated insert responses" ON "public"."responses" FOR INSERT WITH CHECK ((( SELECT "auth"."uid"() AS "uid") = "user_id"));



CREATE POLICY "Authenticated read arm" ON "public"."rando_arm" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Authenticated read case order" ON "public"."rando_case_order" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Authenticated read counter" ON "public"."reader_counter" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Authenticated update counter" ON "public"."reader_counter" FOR UPDATE TO "authenticated" USING ((( SELECT "auth"."uid"() AS "uid") IS NOT NULL)) WITH CHECK ((( SELECT "auth"."uid"() AS "uid") IS NOT NULL));



CREATE POLICY "Readers view own responses" ON "public"."responses" FOR SELECT USING ((( SELECT "auth"."uid"() AS "uid") = "user_id"));



CREATE POLICY "Readers view own survey" ON "public"."survey_responses" FOR SELECT TO "authenticated" USING ((( SELECT "auth"."uid"() AS "uid") = "user_id"));



ALTER TABLE "public"."approved_emails" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."rando_arm" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."rando_case_order" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."reader_counter" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."reader_registry" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."responses" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."survey_responses" ENABLE ROW LEVEL SECURITY;




ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";






















































































































































GRANT ALL ON FUNCTION "public"."generate_reader_id"() TO "anon";
GRANT ALL ON FUNCTION "public"."generate_reader_id"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."generate_reader_id"() TO "service_role";


















GRANT ALL ON TABLE "public"."approved_emails" TO "anon";
GRANT ALL ON TABLE "public"."approved_emails" TO "authenticated";
GRANT ALL ON TABLE "public"."approved_emails" TO "service_role";



GRANT ALL ON TABLE "public"."rando_arm" TO "anon";
GRANT ALL ON TABLE "public"."rando_arm" TO "authenticated";
GRANT ALL ON TABLE "public"."rando_arm" TO "service_role";



GRANT ALL ON TABLE "public"."rando_case_order" TO "anon";
GRANT ALL ON TABLE "public"."rando_case_order" TO "authenticated";
GRANT ALL ON TABLE "public"."rando_case_order" TO "service_role";



GRANT ALL ON TABLE "public"."reader_counter" TO "anon";
GRANT ALL ON TABLE "public"."reader_counter" TO "authenticated";
GRANT ALL ON TABLE "public"."reader_counter" TO "service_role";



GRANT ALL ON TABLE "public"."reader_registry" TO "anon";
GRANT ALL ON TABLE "public"."reader_registry" TO "authenticated";
GRANT ALL ON TABLE "public"."reader_registry" TO "service_role";



GRANT ALL ON SEQUENCE "public"."reader_registry_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."reader_registry_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."reader_registry_id_seq" TO "service_role";



GRANT ALL ON TABLE "public"."responses" TO "anon";
GRANT ALL ON TABLE "public"."responses" TO "authenticated";
GRANT ALL ON TABLE "public"."responses" TO "service_role";



GRANT ALL ON SEQUENCE "public"."responses_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."responses_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."responses_id_seq" TO "service_role";



GRANT ALL ON TABLE "public"."survey_responses" TO "anon";
GRANT ALL ON TABLE "public"."survey_responses" TO "authenticated";
GRANT ALL ON TABLE "public"."survey_responses" TO "service_role";



GRANT ALL ON SEQUENCE "public"."survey_responses_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."survey_responses_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."survey_responses_id_seq" TO "service_role";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";































