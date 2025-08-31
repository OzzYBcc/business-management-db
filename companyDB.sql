--
-- PostgreSQL database dump
--

-- Dumped from database version 17.5
-- Dumped by pg_dump version 17.0

-- Started on 2025-05-30 20:30:09 EEST

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

DROP DATABASE "companyDB";
--
-- TOC entry 3735 (class 1262 OID 16647)
-- Name: companyDB; Type: DATABASE; Schema: -; Owner: postgres
--

CREATE DATABASE "companyDB" WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'C';


ALTER DATABASE "companyDB" OWNER TO postgres;

\connect "companyDB"

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 233 (class 1255 OID 16696)
-- Name: adjust_manager_salary_and_budget(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.adjust_manager_salary_and_budget() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    manager_salary DECIMAL(10,2);
    dept_budget DECIMAL(12,2);
    total_salaries DECIMAL(12,2);
    dept_name VARCHAR(50);
BEGIN
    -- Έλεγχος για κάθε τμήμα στο οποίο εργάζεται ο υπάλληλος
    FOR dept_name IN
        SELECT dept_name FROM Works_In WHERE amka = NEW.amka
    LOOP
        -- Μισθός του μάνατζερ
        SELECT salary INTO manager_salary
        FROM Employees
        WHERE amka = (SELECT manager_amka FROM Departments WHERE dept_name = dept_name);

        -- Αν ο μισθός του υπαλλήλου είναι μεγαλύτερος ή ίσος και ο μάνατζερ υπάρχει, αύξηση του μισθού του μάνατζερ
        IF manager_salary IS NOT NULL AND NEW.salary >= manager_salary THEN
            UPDATE Employees
            SET salary = NEW.salary + 1000
            WHERE amka = (SELECT manager_amka FROM Departments WHERE dept_name = dept_name);
        END IF;

        -- Υπολογισμός συνολικών μισθών στο τμήμα
        SELECT SUM(e.salary * w.percentage / 100) INTO total_salaries
        FROM Employees e
        JOIN Works_In w ON e.amka = w.amka
        WHERE w.dept_name = dept_name;

        -- Ενημέρωση προϋπολογισμού αν χρειάζεται
        SELECT budget INTO dept_budget
        FROM Departments
        WHERE dept_name = dept_name;

        IF total_salaries IS NOT NULL AND total_salaries > dept_budget THEN
            UPDATE Departments
            SET budget = total_salaries + 10000
            WHERE dept_name = dept_name;
        END IF;
    END LOOP;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.adjust_manager_salary_and_budget() OWNER TO postgres;

--
-- TOC entry 220 (class 1255 OID 16691)
-- Name: check_manager_age(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.check_manager_age() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.manager_amka IS NOT NULL THEN
        IF (SELECT age FROM Employees WHERE amka = NEW.manager_amka) < 30 THEN
            RAISE EXCEPTION 'Manager with AMKA % must be at least 30 years old', NEW.manager_amka;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.check_manager_age() OWNER TO postgres;

--
-- TOC entry 221 (class 1255 OID 16693)
-- Name: check_total_percentage(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.check_total_percentage() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (
        SELECT SUM(percentage)
        FROM Works_In
        WHERE amka = NEW.amka
        GROUP BY amka
    ) + NEW.percentage > 100 THEN
        RAISE EXCEPTION 'Total percentage for employee % exceeds 100%%', NEW.amka;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.check_total_percentage() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 218 (class 1259 OID 16665)
-- Name: departments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.departments (
    dept_name character varying(50) NOT NULL,
    budget numeric(12,2) NOT NULL,
    manager_amka character varying(11)
);


ALTER TABLE public.departments OWNER TO postgres;

--
-- TOC entry 217 (class 1259 OID 16658)
-- Name: employees; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.employees (
    amka character varying(11) NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    age integer,
    salary numeric(10,2),
    phone character varying(15),
    CONSTRAINT employees_age_check CHECK ((age >= 0)),
    CONSTRAINT employees_salary_check CHECK ((salary >= (30000)::numeric))
);


ALTER TABLE public.employees OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 16675)
-- Name: works_in; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.works_in (
    amka character varying(11) NOT NULL,
    dept_name character varying(50) NOT NULL,
    percentage numeric(5,2),
    CONSTRAINT works_in_percentage_check CHECK (((percentage >= (0)::numeric) AND (percentage <= (100)::numeric)))
);


ALTER TABLE public.works_in OWNER TO postgres;

--
-- TOC entry 3728 (class 0 OID 16665)
-- Dependencies: 218
-- Data for Name: departments; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.departments (dept_name, budget, manager_amka) VALUES ('Προσωπικό', 2000000.00, '12345678901');
INSERT INTO public.departments (dept_name, budget, manager_amka) VALUES ('Πωλήσεις', 1000000.00, '12345678904');
INSERT INTO public.departments (dept_name, budget, manager_amka) VALUES ('Λογιστήριο', 800000.00, '12345678905');
INSERT INTO public.departments (dept_name, budget, manager_amka) VALUES ('Ανάπτυξη', 1500000.00, '12345678907');
INSERT INTO public.departments (dept_name, budget, manager_amka) VALUES ('Μάρκετινγκ', 700000.00, '12345678911');
INSERT INTO public.departments (dept_name, budget, manager_amka) VALUES ('Έρευνα', 600000.00, '12345678912');


--
-- TOC entry 3727 (class 0 OID 16658)
-- Dependencies: 217
-- Data for Name: employees; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678901', 'Νίκος', 'Παπαδόπουλος', 35, 45000.00, '+306912345678');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678902', 'Μαρία', 'Καραγιάννη', 42, 60000.00, '+306923456789');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678903', 'Γιώργος', 'Δημητρίου', 28, 32000.00, '+306934567890');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678904', 'Ελένη', 'Αναστασίου', 50, 75000.00, '+306945678901');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678905', 'Δημήτρης', 'Κωνσταντίνου', 33, 50000.00, '+306956789012');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678906', 'Αννα', 'Παπακώστα', 29, 40000.00, '+306967890123');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678907', 'Κώστας', 'Γεωργίου', 45, 80000.00, '+306978901234');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678908', 'Σοφία', 'Μιχαηλίδου', 38, 55000.00, '+306989012345');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678909', 'Παναγιώτης', 'Αλεξίου', 27, 35000.00, '+306990123456');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678910', 'Χριστίνα', 'Νικολάου', 40, 65000.00, '+306901234567');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678911', 'Αλέξανδρος', 'Καλλίδης', 37, 1200000.00, '+306911234567');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678912', 'Βασιλική', 'Παπανικολάου', 41, 1100000.00, '+306922345678');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678913', 'Στέφανος', 'Μακρής', 34, 1050000.00, '+306933456789');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678941', 'Αριστείδης', 'Κουτσούκος', 30, 45000.00, '+306911112345');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678942', 'Ευδοκία', 'Παπαμιχαήλ', 33, 48000.00, '+306922223456');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678943', 'Κωνσταντίνος', 'Λυμπέρης', 29, 42000.00, '+306933334567');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678944', 'Θάλεια', 'Γιαννακοπούλου', 35, 50000.00, '+306944445678');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678945', 'Ηλίας', 'Καραγιάννης', 31, 47000.00, '+306955556789');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678946', 'Παρασκευή', 'Μακρή', 28, 43000.00, '+306966667890');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678947', 'Γεράσιμος', 'Παπαδόπουλος', 34, 51000.00, '+306977778901');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678948', 'Σταυρούλα', 'Καλογιάννη', 32, 49000.00, '+306988889012');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678949', 'Βασίλης', 'Αντωνίου', 30, 46000.00, '+306999990123');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678950', 'Μυρτώ', 'Καραβούλια', 33, 52000.00, '+306900001234');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678951', 'Δημοσθένης', 'Παπακώστας', 31, 48000.00, '+306911112346');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678952', 'Αικατερίνη', 'Κουτσοδήμου', 35, 50000.00, '+306922223457');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678953', 'Ευάγγελος', 'Μαργαρίτης', 29, 43000.00, '+306933334568');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678954', 'Χρυσούλα', 'Γεωργίου', 32, 47000.00, '+306944445679');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678955', 'Ιάσων', 'Παπανικολάου', 30, 49000.00, '+306955556790');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678956', 'Αναστασία', 'Καψάλη', 34, 51000.00, '+306966667901');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678957', 'Θεμιστοκλής', 'Κατσαρός', 31, 46000.00, '+306977778902');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678958', 'Λυδία', 'Παπαδημητρίου', 33, 48000.00, '+306988889013');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678959', 'Σωτήρης', 'Λαμπρόπουλος', 28, 42000.00, '+306999990124');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678960', 'Ελένη', 'Κουτσούρη', 35, 50000.00, '+306900001235');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678961', 'Ανδρέας', 'Μανωλίδης', 30, 47000.00, '+306911112347');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678962', 'Μαρία', 'Ανδρεάδου', 32, 49000.00, '+306922223458');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678963', 'Παντελής', 'Καραλής', 34, 51000.00, '+306933334569');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678964', 'Άννα', 'Μακροπούλου', 29, 43000.00, '+306944445680');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678965', 'Νικόλαος', 'Σταματίου', 31, 46000.00, '+306955556791');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678966', 'Καλλιόπη', 'Καλογήρου', 33, 48000.00, '+306966667902');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678967', 'Γιώργος', 'Τριανταφύλλου', 30, 50000.00, '+306977778903');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678968', 'Σοφία', 'Νικηφορίδου', 35, 52000.00, '+306988889014');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678969', 'Χρήστος', 'Παπακωνσταντίνου', 32, 47000.00, '+306999990125');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678970', 'Βικτώρια', 'Κουτσούρη', 34, 49000.00, '+306900001236');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678971', 'Κυριάκος', 'Λυμπέρης', 29, 43000.00, '+306911112348');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678972', 'Ευγενία', 'Γιαννακοπούλου', 31, 46000.00, '+306922223459');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678973', 'Φίλιππος', 'Καραγιάννης', 33, 48000.00, '+306933334570');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678974', 'Αθηνά', 'Μακρή', 30, 50000.00, '+306944445681');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678975', 'Δημήτρης', 'Παπαδόπουλος', 35, 51000.00, '+306955556792');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678976', 'Ειρήνη', 'Καλογιάννη', 32, 47000.00, '+306966667903');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678977', 'Πέτρος', 'Αντωνίου', 34, 49000.00, '+306977778904');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678978', 'Ζωή', 'Καραμανλή', 30, 45000.00, '+306911112349');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678979', 'Αλέκος', 'Παπαγιάννης', 32, 47000.00, '+306922223460');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678980', 'Μαργαρίτα', 'Κουτσούκου', 34, 49000.00, '+306933334571');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678981', 'Νίκος', 'Μακρής', 31, 46000.00, '+306944445682');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678982', 'Ελένη', 'Παπακώστα', 33, 48000.00, '+306955556793');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678983', 'Γιάννης', 'Αντωνίου', 29, 42000.00, '+306966667904');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678984', 'Μαρία', 'Καλογήρου', 35, 50000.00, '+306977778905');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678985', 'Παναγιώτης', 'Λυμπέρης', 30, 47000.00, '+306988889015');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678986', 'Σοφία', 'Γιαννακοπούλου', 32, 49000.00, '+306999990126');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678987', 'Κώστας', 'Καραγιάννης', 34, 51000.00, '+306900001237');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678988', 'Αθηνά', 'Μακροπούλου', 31, 46000.00, '+306911112350');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678989', 'Δημήτρης', 'Παπαδόπουλος', 33, 48000.00, '+306922223461');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678990', 'Ευαγγελία', 'Κουτσούρη', 30, 47000.00, '+306933334572');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678991', 'Θανάσης', 'Καραλής', 35, 50000.00, '+306944445683');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678992', 'Χρήστος', 'Σταματίου', 32, 49000.00, '+306955556794');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678993', 'Αννα', 'Νικηφορίδου', 34, 46000.00, '+306966667905');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678994', 'Βασίλης', 'Τριανταφύλλου', 31, 48000.00, '+306977778906');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678995', 'Κώστας', 'Παπαγεωργίου', 35, 45000.00, '+306911112351');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678996', 'Ελένη', 'Καραμιχάλη', 29, 48000.00, '+306922223462');
INSERT INTO public.employees (amka, first_name, last_name, age, salary, phone) VALUES ('12345678997', 'Νίκος', 'Ανδρεάδης', 42, 52000.00, '+306933334573');


--
-- TOC entry 3729 (class 0 OID 16675)
-- Dependencies: 219
-- Data for Name: works_in; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678901', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678902', 'Ανάπτυξη', 80.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678902', 'Πωλήσεις', 20.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678903', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678904', 'Λογιστήριο', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678904', 'Προσωπικό', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678905', 'Λογιστήριο', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678906', 'Ανάπτυξη', 70.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678906', 'Πωλήσεις', 30.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678907', 'Προσωπικό', 60.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678907', 'Λογιστήριο', 40.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678908', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678909', 'Πωλήσεις', 80.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678910', 'Προσωπικό', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678911', 'Μάρκετινγκ', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678912', 'Έρευνα', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678913', 'Μάρκετινγκ', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678913', 'Έρευνα', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678941', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678942', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678943', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678944', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678945', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678946', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678947', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678948', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678949', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678950', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678951', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678952', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678953', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678954', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678955', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678956', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678957', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678958', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678959', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678960', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678961', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678962', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678963', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678964', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678965', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678966', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678967', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678968', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678969', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678970', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678971', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678972', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678973', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678974', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678975', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678976', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678977', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678978', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678979', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678980', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678981', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678982', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678983', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678984', 'Προσωπικό', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678985', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678986', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678987', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678988', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678989', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678990', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678991', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678992', 'Ανάπτυξη', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678993', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678994', 'Πωλήσεις', 100.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678995', 'Προσωπικό', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678995', 'Ανάπτυξη', 50.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678996', 'Προσωπικό', 60.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678996', 'Ανάπτυξη', 40.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678997', 'Προσωπικό', 70.00);
INSERT INTO public.works_in (amka, dept_name, percentage) VALUES ('12345678997', 'Ανάπτυξη', 30.00);


--
-- TOC entry 3573 (class 2606 OID 16669)
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (dept_name);


--
-- TOC entry 3571 (class 2606 OID 16664)
-- Name: employees employees_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT employees_pkey PRIMARY KEY (amka);


--
-- TOC entry 3575 (class 2606 OID 16680)
-- Name: works_in works_in_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.works_in
    ADD CONSTRAINT works_in_pkey PRIMARY KEY (amka, dept_name);


--
-- TOC entry 3580 (class 2620 OID 16692)
-- Name: departments manager_age_trigger; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER manager_age_trigger BEFORE INSERT OR UPDATE OF manager_amka ON public.departments FOR EACH ROW EXECUTE FUNCTION public.check_manager_age();


--
-- TOC entry 3581 (class 2620 OID 16694)
-- Name: works_in percentage_trigger; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER percentage_trigger BEFORE INSERT OR UPDATE ON public.works_in FOR EACH ROW EXECUTE FUNCTION public.check_total_percentage();


--
-- TOC entry 3579 (class 2620 OID 16697)
-- Name: employees salary_budget_trigger; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER salary_budget_trigger AFTER UPDATE OF salary ON public.employees FOR EACH ROW EXECUTE FUNCTION public.adjust_manager_salary_and_budget();


--
-- TOC entry 3576 (class 2606 OID 16670)
-- Name: departments departments_manager_amka_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_manager_amka_fkey FOREIGN KEY (manager_amka) REFERENCES public.employees(amka);


--
-- TOC entry 3577 (class 2606 OID 16681)
-- Name: works_in works_in_amka_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.works_in
    ADD CONSTRAINT works_in_amka_fkey FOREIGN KEY (amka) REFERENCES public.employees(amka);


--
-- TOC entry 3578 (class 2606 OID 16686)
-- Name: works_in works_in_dept_name_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.works_in
    ADD CONSTRAINT works_in_dept_name_fkey FOREIGN KEY (dept_name) REFERENCES public.departments(dept_name);


-- Completed on 2025-05-30 20:30:10 EEST

--
-- PostgreSQL database dump complete
--

-- Απαντήσεις στα ερωτήματα 2 και 3:

-- 2α:

SELECT e.first_name, e.last_name, e.age
FROM Employees e
JOIN Works_In w1 ON e.amka = w1.amka
JOIN Works_In w2 ON e.amka = w2.amka
WHERE w1.dept_name = 'Ανάπτυξη' AND w2.dept_name = 'Πωλήσεις';

-- 2β:

SELECT e.first_name, e.last_name
FROM Employees e
JOIN Works_In w ON e.amka = w.amka
JOIN Departments d ON w.dept_name = d.dept_name
GROUP BY e.amka, e.first_name, e.last_name
HAVING e.salary > MIN(d.budget);

-- 2γ:

SELECT manager_amka
FROM Departments
WHERE budget > 1000000;

-- 2δ:

SELECT d.dept_name, m.first_name AS manager_first_name, m.last_name AS manager_last_name,
       e.first_name AS employee_first_name, e.last_name AS employee_last_name
FROM Departments d
JOIN Employees m ON d.manager_amka = m.amka
JOIN Works_In w ON d.dept_name = w.dept_name
JOIN Employees e ON w.amka = e.amka
ORDER BY d.dept_name, e.last_name;


-- 2ε:

SELECT w.dept_name, COUNT(w.amka) AS employee_count, SUM(w.percentage)/100 AS full_time_equivalent
FROM Works_In w
GROUP BY w.dept_name
HAVING SUM(w.percentage)/100 >= 20
ORDER BY w.dept_name;