-- ================================================================
-- DATABASE DEPLOYMENT SCRIPT
-- Subscription & Membership Management System
-- SQL Server (T-SQL)
-- ================================================================
-- This script covers the full deployment process:
--   1. Pre-deployment checks
--   2. Database creation with configuration
--   3. Full schema + data deployment (calls all previous scripts)
--   4. Post-deployment validation
--   5. Backup setup
--   6. Deployment verification report
-- ================================================================

USE master;
GO


-- ================================================================
-- STEP 1: PRE-DEPLOYMENT CHECKS
-- Verify the server is reachable and check SQL Server version.
-- ================================================================

-- Check SQL Server version
SELECT
    @@SERVERNAME                        AS server_name,
    @@VERSION                           AS sql_version,
    SERVERPROPERTY('Edition')           AS edition,
    SERVERPROPERTY('ProductVersion')    AS product_version,
    SERVERPROPERTY('Collation')         AS server_collation;
GO

-- Check if the database already exists before creating
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'subscription_system')
BEGIN
    PRINT 'WARNING: Database subscription_system already exists.';
    PRINT 'Drop it manually if you want a clean deployment:';
    PRINT '  ALTER DATABASE subscription_system SET SINGLE_USER WITH ROLLBACK IMMEDIATE;';
    PRINT '  DROP DATABASE subscription_system;';
END
ELSE
    PRINT 'OK: Database does not exist yet. Ready to deploy.';
GO


-- ================================================================
-- STEP 2: CREATE THE DATABASE WITH EXPLICIT CONFIGURATION
-- ================================================================

-- Drop and recreate cleanly (comment this out if you want to keep existing data)
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'subscription_system')
BEGIN
    ALTER DATABASE subscription_system SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE subscription_system;
    PRINT 'Existing database dropped.';
END
GO

CREATE DATABASE subscription_system
    COLLATE SQL_Latin1_General_CP1_CI_AS;  -- Case-insensitive, accent-sensitive
GO

PRINT 'Database subscription_system created successfully.';
GO

USE subscription_system;
GO

-- Set recommended database options for a production deployment
ALTER DATABASE subscription_system SET RECOVERY FULL;           -- Full recovery model for backups
ALTER DATABASE subscription_system SET AUTO_SHRINK OFF;         -- Prevent automatic file shrink
ALTER DATABASE subscription_system SET AUTO_UPDATE_STATISTICS ON; -- Keep query plans accurate
ALTER DATABASE subscription_system SET READ_COMMITTED_SNAPSHOT ON; -- Reduce blocking
GO

PRINT 'Database options configured.';
GO


-- ================================================================
-- STEP 3: SCHEMA DEPLOYMENT — TABLES
-- ================================================================

CREATE TABLE [user] (
    user_id        INT IDENTITY(1,1) PRIMARY KEY,
    name           VARCHAR(100) NOT NULL,
    email          VARCHAR(100) UNIQUE NOT NULL,
    contact_number VARCHAR(20),
    username       VARCHAR(50)  UNIQUE NOT NULL,
    password       VARCHAR(100) NOT NULL,
    account_status VARCHAR(10)  DEFAULT 'active'
        CHECK (account_status IN ('active','inactive'))
);
GO

CREATE TABLE [plan] (
    plan_id     INT IDENTITY(1,1) PRIMARY KEY,
    plan_name   VARCHAR(100)  NOT NULL,
    description VARCHAR(MAX),
    duration    INT           NOT NULL,
    price       DECIMAL(10,2) NOT NULL
);
GO

CREATE TABLE discount (
    discount_id         INT IDENTITY(1,1) PRIMARY KEY,
    code                VARCHAR(50) NOT NULL,
    description         VARCHAR(MAX),
    discount_percentage DECIMAL(5,2) CHECK (discount_percentage > 0),
    start_date          DATE,
    end_date            DATE,
    plan_id             INT,
    CONSTRAINT fk_discount_plan FOREIGN KEY (plan_id) REFERENCES [plan](plan_id)
);
GO

CREATE TABLE subscription (
    subscription_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id         INT NOT NULL,
    plan_id         INT NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    status          VARCHAR(10) DEFAULT 'active',
    FOREIGN KEY (user_id) REFERENCES [user](user_id),
    FOREIGN KEY (plan_id) REFERENCES [plan](plan_id)
);
GO

CREATE TABLE SubscriptionLog (
    log_id          INT IDENTITY(1,1) PRIMARY KEY,
    subscription_id INT,
    old_status      VARCHAR(10),
    new_status      VARCHAR(10),
    changed_at      DATETIME DEFAULT GETDATE()
);
GO

CREATE TABLE payment (
    payment_id      INT IDENTITY(1,1) PRIMARY KEY,
    subscription_id INT NOT NULL,
    amount          DECIMAL(10,2) NOT NULL,
    payment_date    DATE NOT NULL,
    payment_method  VARCHAR(50),
    payment_status  VARCHAR(10) DEFAULT 'pending'
        CHECK (payment_status IN ('successful','pending','failed')),
    FOREIGN KEY (subscription_id) REFERENCES subscription(subscription_id)
);
GO

PRINT 'All tables created successfully.';
GO


-- ================================================================
-- STEP 4: SEED DATA
-- ================================================================

INSERT INTO [user] (name, email, contact_number, username, password, account_status)
VALUES
('Liam Johnson',       'liam.johnson@example.com',       '+1-202-555-0101', 'liam_j',        'Password123!', 'active'),
('Emma Smith',         'emma.smith@example.com',         '+1-202-555-0102', 'emma_s',        'Password123!', 'active'),
('Noah Williams',      'noah.williams@example.com',      '+1-202-555-0103', 'noah_w',        'Password123!', 'active'),
('Olivia Brown',       'olivia.brown@example.com',       '+1-202-555-0104', 'olivia_b',      'Password123!', 'active'),
('William Jones',      'william.jones@example.com',      '+1-202-555-0105', 'william_j',     'Password123!', 'inactive'),
('Ava Garcia',         'ava.garcia@example.com',         '+1-202-555-0106', 'ava_g',         'Password123!', 'active'),
('James Miller',       'james.miller@example.com',       '+1-202-555-0107', 'james_m',       'Password123!', 'active'),
('Sophia Davis',       'sophia.davis@example.com',       '+1-202-555-0108', 'sophia_d',      'Password123!', 'active'),
('Benjamin Rodriguez', 'benjamin.rodriguez@example.com', '+1-202-555-0109', 'benjamin_r',    'Password123!', 'inactive'),
('Isabella Martinez',  'isabella.martinez@example.com',  '+1-202-555-0110', 'isabella_m',    'Password123!', 'active'),
('Lucas Hernandez',    'lucas.hernandez@example.com',    '+1-202-555-0111', 'lucas_h',       'Password123!', 'active'),
('Mia Lopez',          'mia.lopez@example.com',          '+1-202-555-0112', 'mia_l',         'Password123!', 'active'),
('Mason Gonzalez',     'mason.gonzalez@example.com',     '+1-202-555-0113', 'mason_g',       'Password123!', 'active'),
('Charlotte Wilson',   'charlotte.wilson@example.com',   '+1-202-555-0114', 'charlotte_w',   'Password123!', 'active'),
('Ethan Anderson',     'ethan.anderson@example.com',     '+1-202-555-0115', 'ethan_a',       'Password123!', 'inactive'),
('Amelia Thomas',      'amelia.thomas@example.com',      '+1-202-555-0116', 'amelia_t',      'Password123!', 'active'),
('Alexander Taylor',   'alexander.taylor@example.com',   '+1-202-555-0117', 'alexander_t',   'Password123!', 'active'),
('Harper Moore',       'harper.moore@example.com',       '+1-202-555-0118', 'harper_m',      'Password123!', 'active'),
('Michael Jackson',    'michael.jackson@example.com',    '+1-202-555-0119', 'michael_j',     'Password123!', 'active'),
('Evelyn Martin',      'evelyn.martin@example.com',      '+1-202-555-0120', 'evelyn_m',      'Password123!', 'active'),
('Daniel Lee',         'daniel.lee@example.com',         '+1-202-555-0121', 'daniel_l',      'Password123!', 'active'),
('Abigail Perez',      'abigail.perez@example.com',      '+1-202-555-0122', 'abigail_p',     'Password123!', 'active'),
('Matthew Thompson',   'matthew.thompson@example.com',   '+1-202-555-0123', 'matthew_t',     'Password123!', 'inactive'),
('Emily White',        'emily.white@example.com',        '+1-202-555-0124', 'emily_w',       'Password123!', 'active'),
('Joseph Harris',      'joseph.harris@example.com',      '+1-202-555-0125', 'joseph_h',      'Password123!', 'active'),
('Elizabeth Sanchez',  'elizabeth.sanchez@example.com',  '+1-202-555-0126', 'elizabeth_s',   'Password123!', 'active'),
('David Clark',        'david.clark@example.com',        '+1-202-555-0127', 'david_c',       'Password123!', 'active'),
('Sofia Ramirez',      'sofia.ramirez@example.com',      '+1-202-555-0128', 'sofia_r',       'Password123!', 'active'),
('Andrew Lewis',       'andrew.lewis@example.com',       '+1-202-555-0129', 'andrew_l',      'Password123!', 'inactive'),
('Avery Robinson',     'avery.robinson@example.com',     '+1-202-555-0130', 'avery_r',       'Password123!', 'active'),
('Joshua Walker',      'joshua.walker@example.com',      '+1-202-555-0131', 'joshua_w',      'Password123!', 'active'),
('Ella Young',         'ella.young@example.com',         '+1-202-555-0132', 'ella_y',        'Password123!', 'active'),
('Christopher Allen',  'christopher.allen@example.com',  '+1-202-555-0133', 'christopher_a', 'Password123!', 'active'),
('Madison King',       'madison.king@example.com',       '+1-202-555-0134', 'madison_k',     'Password123!', 'active'),
('Anthony Scott',      'anthony.scott@example.com',      '+1-202-555-0135', 'anthony_s',     'Password123!', 'inactive'),
('Scarlett Green',     'scarlett.green@example.com',     '+1-202-555-0136', 'scarlett_g',    'Password123!', 'active'),
('Ryan Baker',         'ryan.baker@example.com',         '+1-202-555-0137', 'ryan_b',        'Password123!', 'active'),
('Victoria Adams',     'victoria.adams@example.com',     '+1-202-555-0138', 'victoria_a',    'Password123!', 'active'),
('Nathan Nelson',      'nathan.nelson@example.com',      '+1-202-555-0139', 'nathan_n',      'Password123!', 'active'),
('Hannah Carter',      'hannah.carter@example.com',      '+1-202-555-0140', 'hannah_c',      'Password123!', 'active'),
('Logan Mitchell',     'logan.mitchell@example.com',     '+1-202-555-0141', 'logan_m',       'Password123!', 'active'),
('Lillian Perez',      'lillian.perez@example.com',      '+1-202-555-0142', 'lillian_p',     'Password123!', 'active'),
('Caleb Roberts',      'caleb.roberts@example.com',      '+1-202-555-0143', 'caleb_r',       'Password123!', 'inactive'),
('Grace Turner',       'grace.turner@example.com',       '+1-202-555-0144', 'grace_t',       'Password123!', 'active'),
('Christian Phillips', 'christian.phillips@example.com', '+1-202-555-0145', 'christian_p',   'Password123!', 'active'),
('Chloe Campbell',     'chloe.campbell@example.com',     '+1-202-555-0146', 'chloe_c',       'Password123!', 'active'),
('Jonathan Parker',    'jonathan.parker@example.com',    '+1-202-555-0147', 'jonathan_p',    'Password123!', 'active'),
('Penelope Evans',     'penelope.evans@example.com',     '+1-202-555-0148', 'penelope_e',    'Password123!', 'active'),
('Dylan Edwards',      'dylan.edwards@example.com',      '+1-202-555-0149', 'dylan_e',       'Password123!', 'inactive'),
('Riley Collins',      'riley.collins@example.com',      '+1-202-555-0150', 'riley_c',       'Password123!', 'active'),
('Aaron Stewart',      'aaron.stewart@example.com',      '+1-202-555-0151', 'aaron_s',       'Password123!', 'active'),
('Layla Sanchez',      'layla.sanchez@example.com',      '+1-202-555-0152', 'layla_s',       'Password123!', 'active'),
('Brandon Morris',     'brandon.morris@example.com',     '+1-202-555-0153', 'brandon_m',     'Password123!', 'active'),
('Nora Rogers',        'nora.rogers@example.com',        '+1-202-555-0154', 'nora_r',        'Password123!', 'active'),
('Adam Reed',          'adam.reed@example.com',          '+1-202-555-0155', 'adam_r',        'Password123!', 'inactive'),
('Addison Cook',       'addison.cook@example.com',       '+1-202-555-0156', 'addison_c',     'Password123!', 'active'),
('Justin Morgan',      'justin.morgan@example.com',      '+1-202-555-0157', 'justin_m',      'Password123!', 'active'),
('Aubrey Bell',        'aubrey.bell@example.com',        '+1-202-555-0158', 'aubrey_b',      'Password123!', 'active'),
('Kevin Murphy',       'kevin.murphy@example.com',       '+1-202-555-0159', 'kevin_m',       'Password123!', 'active'),
('Elizabeth Bailey',   'elizabeth.bailey@example.com',   '+1-202-555-0160', 'elizabeth_b',   'Password123!', 'active'),
('Brian Rivera',       'brian.rivera@example.com',       '+1-202-555-0161', 'brian_r',       'Password123!', 'active'),
('Ariana Cooper',      'ariana.cooper@example.com',      '+1-202-555-0162', 'ariana_c',      'Password123!', 'active'),
('Samuel Richardson',  'samuel.richardson@example.com',  '+1-202-555-0163', 'samuel_r',      'Password123!', 'active'),
('Hailey Cox',         'hailey.cox@example.com',         '+1-202-555-0164', 'hailey_c',      'Password123!', 'active'),
('Jason Howard',       'jason.howard@example.com',       '+1-202-555-0165', 'jason_h',       'Password123!', 'active'),
('Leah Ward',          'leah.ward@example.com',          '+1-202-555-0166', 'leah_w',        'Password123!', 'active'),
('Charles Torres',     'charles.torres@example.com',     '+1-202-555-0167', 'charles_t',     'Password123!', 'inactive'),
('Lily Peterson',      'lily.peterson@example.com',      '+1-202-555-0168', 'lily_p',        'Password123!', 'active'),
('Thomas Gray',        'thomas.gray@example.com',        '+1-202-555-0169', 'thomas_g',      'Password123!', 'active'),
('Aurora Ramirez',     'aurora.ramirez@example.com',     '+1-202-555-0170', 'aurora_r',      'Password123!', 'active'),
('Nicholas James',     'nicholas.james@example.com',     '+1-202-555-0171', 'nicholas_j',    'Password123!', 'active'),
('Savannah Watson',    'savannah.watson@example.com',    '+1-202-555-0172', 'savannah_w',    'Password123!', 'active'),
('Hunter Brooks',      'hunter.brooks@example.com',      '+1-202-555-0173', 'hunter_b',      'Password123!', 'active'),
('Zoe Kelly',          'zoe.kelly@example.com',          '+1-202-555-0174', 'zoe_k',         'Password123!', 'active'),
('Cameron Sanders',    'cameron.sanders@example.com',    '+1-202-555-0175', 'cameron_s',     'Password123!', 'active'),
('Stella Price',       'stella.price@example.com',       '+1-202-555-0176', 'stella_p',      'Password123!', 'active'),
('Eli Bennett',        'eli.bennett@example.com',        '+1-202-555-0177', 'eli_b',         'Password123!', 'active'),
('Paisley Wood',       'paisley.wood@example.com',       '+1-202-555-0178', 'paisley_w',     'Password123!', 'active'),
('Nathaniel Barnes',   'nathaniel.barnes@example.com',   '+1-202-555-0179', 'nathaniel_b',   'Password123!', 'active'),
('Ellie Ross',         'ellie.ross@example.com',         '+1-202-555-0180', 'ellie_r',       'Password123!', 'active'),
('Jonathan Henderson', 'jonathan.henderson@example.com', '+1-202-555-0181', 'jonathan_h',    'Password123!', 'active'),
('Lucy Coleman',       'lucy.coleman@example.com',       '+1-202-555-0182', 'lucy_c',        'Password123!', 'active'),
('Christian Jenkins',  'christian.jenkins@example.com',  '+1-202-555-0183', 'christian_j',   'Password123!', 'active'),
('Anna Perry',         'anna.perry@example.com',         '+1-202-555-0184', 'anna_p',        'Password123!', 'active'),
('Jonathan Powell',    'jonathan.powell@example.com',    '+1-202-555-0185', 'jonathan_p2',   'Password123!', 'inactive'),
('Claire Long',        'claire.long@example.com',        '+1-202-555-0186', 'claire_l',      'Password123!', 'active'),
('Owen Patterson',     'owen.patterson@example.com',     '+1-202-555-0187', 'owen_p',        'Password123!', 'active'),
('Savanna Hughes',     'savanna.hughes@example.com',     '+1-202-555-0188', 'savanna_h',     'Password123!', 'active'),
('Gabriel Flores',     'gabriel.flores@example.com',     '+1-202-555-0189', 'gabriel_f',     'Password123!', 'active'),
('Elliana Washington', 'elliana.washington@example.com', '+1-202-555-0190', 'elliana_w',     'Password123!', 'active'),
('Isaac Butler',       'isaac.butler@example.com',       '+1-202-555-0191', 'isaac_b',       'Password123!', 'active'),
('Nina Simmons',       'nina.simmons@example.com',       '+1-202-555-0192', 'nina_s',        'Password123!', 'active'),
('Christian Foster',   'christian.foster@example.com',   '+1-202-555-0193', 'christian_f',   'Password123!', 'active'),
('Aurora Gonzalez',    'aurora.gonzalez@example.com',    '+1-202-555-0194', 'aurora_g',      'Password123!', 'active'),
('Leo Bryant',         'leo.bryant@example.com',         '+1-202-555-0195', 'leo_b',         'Password123!', 'active'),
('Aria Alexander',     'aria.alexander@example.com',     '+1-202-555-0196', 'aria_a',        'Password123!', 'active'),
('Sebastian Russell',  'sebastian.russell@example.com',  '+1-202-555-0197', 'sebastian_r',   'Password123!', 'active'),
('Violet Griffin',     'violet.griffin@example.com',     '+1-202-555-0198', 'violet_g',      'Password123!', 'active'),
('David Diaz',         'david.diaz@example.com',         '+1-202-555-0199', 'david_d',       'Password123!', 'active'),
('Zoe King',           'zoe.king@example.com',           '+1-202-555-0200', 'zoe_k100',      'Password123!', 'active');
GO

INSERT INTO [plan] (plan_name, description, duration, price)
VALUES
('Basic Monthly',         'Access to basic features for one month',   30,  9.99),
('Premium Monthly',       'Access to all features for one month',     30,  19.99),
('Basic Yearly',          'Access to basic features for one year',    365, 99.99),
('Premium Yearly',        'Access to all features for one year',      365, 199.99),
('Family Plan Monthly',   'Access for up to 5 users, monthly',        30,  29.99),
('Family Plan Yearly',    'Access for up to 5 users, yearly',         365, 299.99),
('Student Plan Monthly',  'Discounted plan for students, monthly',    30,  4.99),
('Student Plan Yearly',   'Discounted plan for students, yearly',     365, 49.99),
('Business Plan Monthly', 'For small businesses, monthly',            30,  49.99),
('Business Plan Yearly',  'For small businesses, yearly',             365, 499.99);
GO

INSERT INTO discount (code, description, discount_percentage, start_date, end_date, plan_id)
VALUES
('DISC10', '10% off Basic Monthly',         10.00, '2026-03-01', '2026-03-31', 1),
('DISC15', '15% off Premium Monthly',       15.00, '2026-03-01', '2026-03-31', 2),
('DISC20', '20% off Basic Yearly',          20.00, '2026-03-01', '2026-03-31', 3),
('DISC25', '25% off Premium Yearly',        25.00, '2026-03-01', '2026-03-31', 4),
('DISC30', '30% off Family Plan Monthly',   30.00, '2026-03-01', '2026-03-31', 5),
('DISC35', '35% off Family Plan Yearly',    35.00, '2026-03-01', '2026-03-31', 6),
('DISC40', '40% off Student Plan Monthly',  40.00, '2026-03-01', '2026-03-31', 7),
('DISC45', '45% off Student Plan Yearly',   45.00, '2026-03-01', '2026-03-31', 8),
('DISC50', '50% off Business Plan Monthly', 50.00, '2026-03-01', '2026-03-31', 9),
('DISC55', '55% off Business Plan Yearly',  55.00, '2026-03-01', '2026-03-31', 10);
GO

INSERT INTO subscription (user_id, plan_id, start_date, end_date, status)
VALUES
(101,1,'2026-01-01','2026-01-31','active'),(102,2,'2026-01-02','2026-02-01','active'),
(103,3,'2026-01-03','2026-02-02','active'),(104,4,'2026-01-04','2026-02-03','active'),
(105,5,'2026-01-05','2026-02-04','active'),(106,6,'2026-01-06','2026-02-05','active'),
(107,7,'2026-01-07','2026-02-06','active'),(108,8,'2026-01-08','2026-02-07','active'),
(109,9,'2026-01-09','2026-02-08','active'),(110,10,'2026-01-10','2026-02-09','active'),
(111,1,'2026-01-11','2026-02-10','expired'),(112,2,'2026-01-12','2026-02-11','expired'),
(113,3,'2026-01-13','2026-02-12','expired'),(114,4,'2026-01-14','2026-02-13','expired'),
(115,5,'2026-01-15','2026-02-14','expired'),(116,6,'2026-01-16','2026-02-15','expired'),
(117,7,'2026-01-17','2026-02-16','expired'),(118,8,'2026-01-18','2026-02-17','expired'),
(119,9,'2026-01-19','2026-02-18','expired'),(120,10,'2026-01-20','2026-02-19','expired'),
(121,1,'2026-01-21','2026-02-20','cancelled'),(122,2,'2026-01-22','2026-02-21','cancelled'),
(123,3,'2026-01-23','2026-02-22','cancelled'),(124,4,'2026-01-24','2026-02-23','cancelled'),
(125,5,'2026-01-25','2026-02-24','cancelled'),(126,6,'2026-01-26','2026-02-25','cancelled'),
(127,7,'2026-01-27','2026-02-26','cancelled'),(128,8,'2026-01-28','2026-02-27','cancelled'),
(129,9,'2026-01-29','2026-02-28','cancelled'),(130,10,'2026-01-30','2026-03-01','cancelled'),
(131,1,'2026-02-01','2026-03-02','active'),(132,2,'2026-02-02','2026-03-03','active'),
(133,3,'2026-02-03','2026-03-04','active'),(134,4,'2026-02-04','2026-03-05','active'),
(135,5,'2026-02-05','2026-03-06','active'),(136,6,'2026-02-06','2026-03-07','active'),
(137,7,'2026-02-07','2026-03-08','active'),(138,8,'2026-02-08','2026-03-09','active'),
(139,9,'2026-02-09','2026-03-10','active'),(140,10,'2026-02-10','2026-03-11','active'),
(141,1,'2026-02-11','2026-03-12','expired'),(142,2,'2026-02-12','2026-03-13','expired'),
(143,3,'2026-02-13','2026-03-14','expired'),(144,4,'2026-02-14','2026-03-15','expired'),
(145,5,'2026-02-15','2026-03-16','expired'),(146,6,'2026-02-16','2026-03-17','expired'),
(147,7,'2026-02-17','2026-03-18','expired'),(148,8,'2026-02-18','2026-03-19','expired'),
(149,9,'2026-02-19','2026-03-20','expired'),(150,10,'2026-02-20','2026-03-21','expired'),
(151,1,'2026-02-21','2026-03-22','cancelled'),(152,2,'2026-02-22','2026-03-23','cancelled'),
(153,3,'2026-02-23','2026-03-24','cancelled'),(154,4,'2026-02-24','2026-03-25','cancelled'),
(155,5,'2026-02-25','2026-03-26','cancelled'),(156,6,'2026-02-26','2026-03-27','cancelled'),
(157,7,'2026-02-27','2026-03-28','cancelled'),(158,8,'2026-02-28','2026-03-29','cancelled'),
(159,9,'2026-03-01','2026-03-30','cancelled'),(160,10,'2026-03-02','2026-03-31','cancelled'),
(161,1,'2026-03-03','2026-04-02','active'),(162,2,'2026-03-04','2026-04-03','active'),
(163,3,'2026-03-05','2026-04-04','active'),(164,4,'2026-03-06','2026-04-05','active'),
(165,5,'2026-03-07','2026-04-06','active'),(166,6,'2026-03-08','2026-04-07','active'),
(167,7,'2026-03-09','2026-04-08','active'),(168,8,'2026-03-10','2026-04-09','active'),
(169,9,'2026-03-11','2026-04-10','active'),(170,10,'2026-03-12','2026-04-11','active'),
(171,1,'2026-03-13','2026-04-12','expired'),(172,2,'2026-03-14','2026-04-13','expired'),
(173,3,'2026-03-15','2026-04-14','expired'),(174,4,'2026-03-16','2026-04-15','expired'),
(175,5,'2026-03-17','2026-04-16','expired'),(176,6,'2026-03-18','2026-04-17','expired'),
(177,7,'2026-03-19','2026-04-18','expired'),(178,8,'2026-03-20','2026-04-19','expired'),
(179,9,'2026-03-21','2026-04-20','expired'),(180,10,'2026-03-22','2026-04-21','expired'),
(181,1,'2026-03-23','2026-04-22','cancelled'),(182,2,'2026-03-24','2026-04-23','cancelled'),
(183,3,'2026-03-25','2026-04-24','cancelled'),(184,4,'2026-03-26','2026-04-25','cancelled'),
(185,5,'2026-03-27','2026-04-26','cancelled'),(186,6,'2026-03-28','2026-04-27','cancelled'),
(187,7,'2026-03-29','2026-04-28','cancelled'),(188,8,'2026-03-30','2026-04-29','cancelled'),
(189,9,'2026-03-31','2026-04-30','cancelled'),(190,10,'2026-04-01','2026-04-30','cancelled'),
(191,1,'2026-04-02','2026-05-02','active'),(192,2,'2026-04-03','2026-05-03','active'),
(193,3,'2026-04-04','2026-05-04','active'),(194,4,'2026-04-05','2026-05-05','active'),
(195,5,'2026-04-06','2026-05-06','active'),(196,6,'2026-04-07','2026-05-07','active'),
(197,7,'2026-04-08','2026-05-08','active'),(198,8,'2026-04-09','2026-05-09','active'),
(199,9,'2026-04-10','2026-05-10','active'),(200,10,'2026-04-11','2026-05-11','active');
GO

INSERT INTO payment (subscription_id, amount, payment_date, payment_method, payment_status)
VALUES
(61,9.99,'2026-03-03','Credit Card','successful'),(62,19.99,'2026-03-04','PayPal','successful'),
(63,29.99,'2026-03-05','Bank Transfer','successful'),(64,14.99,'2026-03-06','Credit Card','successful'),
(65,24.99,'2026-03-07','PayPal','successful'),(66,34.99,'2026-03-08','Credit Card','successful'),
(67,44.99,'2026-03-09','Bank Transfer','successful'),(68,49.99,'2026-03-10','PayPal','successful'),
(69,59.99,'2026-03-11','Credit Card','successful'),(70,69.99,'2026-03-12','Credit Card','successful'),
(71,9.99,'2026-03-13','Credit Card','failed'),(72,19.99,'2026-03-14','PayPal','pending'),
(73,29.99,'2026-03-15','Bank Transfer','successful'),(74,14.99,'2026-03-16','Credit Card','successful'),
(75,24.99,'2026-03-17','PayPal','successful'),(76,34.99,'2026-03-18','Credit Card','successful'),
(77,44.99,'2026-03-19','Bank Transfer','successful'),(78,49.99,'2026-03-20','PayPal','successful'),
(79,59.99,'2026-03-21','Credit Card','successful'),(80,69.99,'2026-03-22','Credit Card','successful'),
(81,9.99,'2026-03-23','Credit Card','successful'),(82,19.99,'2026-03-24','PayPal','successful'),
(83,29.99,'2026-03-25','Bank Transfer','successful'),(84,14.99,'2026-03-26','Credit Card','successful'),
(85,24.99,'2026-03-27','PayPal','successful'),(86,34.99,'2026-03-28','Credit Card','successful'),
(87,44.99,'2026-03-29','Bank Transfer','successful'),(88,49.99,'2026-03-30','PayPal','successful'),
(89,59.99,'2026-03-31','Credit Card','successful'),(90,69.99,'2026-04-01','Credit Card','successful'),
(91,9.99,'2026-04-02','Credit Card','successful'),(92,19.99,'2026-04-03','PayPal','successful'),
(93,29.99,'2026-04-04','Bank Transfer','successful'),(94,14.99,'2026-04-05','Credit Card','successful'),
(95,24.99,'2026-04-06','PayPal','successful'),(96,34.99,'2026-04-07','Credit Card','successful'),
(97,44.99,'2026-04-08','Bank Transfer','successful'),(98,49.99,'2026-04-09','PayPal','successful'),
(99,59.99,'2026-04-10','Credit Card','successful'),(100,69.99,'2026-04-11','Credit Card','successful'),
(101,9.99,'2026-04-12','Credit Card','successful'),(102,19.99,'2026-04-13','PayPal','successful'),
(103,29.99,'2026-04-14','Bank Transfer','successful'),(104,14.99,'2026-04-15','Credit Card','successful'),
(105,24.99,'2026-04-16','PayPal','successful'),(106,34.99,'2026-04-17','Credit Card','successful'),
(107,44.99,'2026-04-18','Bank Transfer','successful'),(108,49.99,'2026-04-19','PayPal','successful'),
(109,59.99,'2026-04-20','Credit Card','successful'),(110,69.99,'2026-04-21','Credit Card','successful'),
(111,9.99,'2026-04-22','Credit Card','failed'),(112,19.99,'2026-04-23','PayPal','pending'),
(113,29.99,'2026-04-24','Bank Transfer','successful'),(114,14.99,'2026-04-25','Credit Card','successful'),
(115,24.99,'2026-04-26','PayPal','successful'),(116,34.99,'2026-04-27','Credit Card','successful'),
(117,44.99,'2026-04-28','Bank Transfer','successful'),(118,49.99,'2026-04-29','PayPal','successful'),
(119,59.99,'2026-04-30','Credit Card','successful'),(120,69.99,'2026-05-01','Credit Card','successful'),
(121,9.99,'2026-05-02','Credit Card','successful'),(122,19.99,'2026-05-03','PayPal','successful'),
(123,29.99,'2026-05-04','Bank Transfer','successful'),(124,14.99,'2026-05-05','Credit Card','successful'),
(125,24.99,'2026-05-06','PayPal','successful'),(126,34.99,'2026-05-07','Credit Card','successful'),
(127,44.99,'2026-05-08','Bank Transfer','successful'),(128,49.99,'2026-05-09','PayPal','successful'),
(129,59.99,'2026-05-10','Credit Card','successful'),(130,69.99,'2026-05-11','Credit Card','successful'),
(131,9.99,'2026-05-12','Credit Card','successful'),(132,19.99,'2026-05-13','PayPal','successful'),
(133,29.99,'2026-05-14','Bank Transfer','successful'),(134,14.99,'2026-05-15','Credit Card','successful'),
(135,24.99,'2026-05-16','PayPal','successful'),(136,34.99,'2026-05-17','Credit Card','successful'),
(137,44.99,'2026-05-18','Bank Transfer','successful'),(138,49.99,'2026-05-19','PayPal','successful'),
(139,59.99,'2026-05-20','Credit Card','successful'),(140,69.99,'2026-05-21','Credit Card','successful'),
(141,9.99,'2026-05-22','Credit Card','failed'),(142,19.99,'2026-05-23','PayPal','pending'),
(143,29.99,'2026-05-24','Bank Transfer','successful'),(144,14.99,'2026-05-25','Credit Card','successful'),
(145,24.99,'2026-05-26','PayPal','successful'),(146,34.99,'2026-05-27','Credit Card','successful'),
(147,44.99,'2026-05-28','Bank Transfer','successful'),(148,49.99,'2026-05-29','PayPal','successful'),
(149,59.99,'2026-05-30','Credit Card','successful'),(150,69.99,'2026-05-31','Credit Card','successful'),
(151,9.99,'2026-06-01','Credit Card','successful'),(152,19.99,'2026-06-02','PayPal','successful'),
(153,29.99,'2026-06-03','Bank Transfer','successful'),(154,14.99,'2026-06-04','Credit Card','successful'),
(155,24.99,'2026-06-05','PayPal','successful'),(156,34.99,'2026-06-06','Credit Card','successful'),
(157,44.99,'2026-06-07','Bank Transfer','successful'),(158,49.99,'2026-06-08','PayPal','successful'),
(159,59.99,'2026-06-09','Credit Card','successful'),(160,69.99,'2026-06-10','Credit Card','successful');
GO

PRINT 'All seed data inserted successfully.';
GO


-- ================================================================
-- STEP 5: INDEXES
-- ================================================================

CREATE INDEX idx_subscription_user_id      ON subscription(user_id);
CREATE INDEX idx_subscription_plan_id      ON subscription(plan_id);
CREATE INDEX idx_subscription_status       ON subscription(status);
CREATE INDEX idx_payment_subscription_id   ON payment(subscription_id);
CREATE INDEX idx_discount_plan_id          ON discount(plan_id);
CREATE INDEX idx_payment_status            ON payment(payment_status);
CREATE INDEX idx_subscription_user_status  ON subscription(user_id, status);
CREATE INDEX idx_payment_subscription_date ON payment(subscription_id, payment_date);
CREATE INDEX idx_subscription_end_date     ON subscription(end_date);
GO

PRINT 'Indexes created successfully.';
GO


-- ================================================================
-- STEP 6: VIEWS
-- ================================================================

CREATE VIEW vw_active_subscriptions AS
SELECT s.subscription_id, u.user_id, u.name AS user_name, u.email,
       p.plan_id, p.plan_name, s.start_date, s.end_date, s.status
FROM subscription s
JOIN [user] u ON s.user_id = u.user_id
JOIN [plan] p ON s.plan_id = p.plan_id
WHERE s.status = 'active';
GO

CREATE VIEW vw_subscription_payments AS
SELECT s.subscription_id, u.name AS user_name, p.plan_name,
       pay.amount, pay.payment_date, pay.payment_method, pay.payment_status
FROM payment pay
JOIN subscription s ON pay.subscription_id = s.subscription_id
JOIN [user] u ON s.user_id = u.user_id
JOIN [plan] p ON s.plan_id = p.plan_id;
GO

CREATE VIEW vw_revenue_per_plan AS
SELECT p.plan_id, p.plan_name, SUM(pay.amount) AS total_revenue
FROM payment pay
JOIN subscription s ON pay.subscription_id = s.subscription_id
JOIN [plan] p ON s.plan_id = p.plan_id
WHERE pay.payment_status = 'successful'
GROUP BY p.plan_id, p.plan_name;
GO

CREATE VIEW vw_payments_with_discount AS
SELECT u.name AS user_name, p.plan_name, d.code AS discount_code,
       d.discount_percentage, pay.amount,
       pay.amount * (1 - ISNULL(d.discount_percentage, 0) / 100.0) AS discounted_amount
FROM payment pay
JOIN subscription s ON pay.subscription_id = s.subscription_id
JOIN [user] u ON s.user_id = u.user_id
JOIN [plan] p ON s.plan_id = p.plan_id
LEFT JOIN discount d ON p.plan_id = d.plan_id
WHERE pay.payment_status = 'successful';
GO

CREATE VIEW vw_expiring_subscriptions AS
SELECT s.subscription_id, u.name AS user_name, p.plan_name, s.end_date, s.status
FROM subscription s
JOIN [user] u ON s.user_id = u.user_id
JOIN [plan] p ON s.plan_id = p.plan_id
WHERE s.end_date BETWEEN GETDATE() AND DATEADD(DAY, 30, GETDATE());
GO

CREATE VIEW vw_subscription_status_counts AS
SELECT status, COUNT(*) AS count
FROM subscription
GROUP BY status;
GO

PRINT 'Views created successfully.';
GO


-- ================================================================
-- STEP 7: TRIGGERS
-- ================================================================

CREATE TRIGGER trg_expire_subscriptions
ON subscription AFTER UPDATE, INSERT AS
BEGIN
    SET NOCOUNT ON;
    UPDATE subscription SET status = 'expired'
    WHERE end_date < CAST(GETDATE() AS DATE) AND status = 'active';
END;
GO

CREATE TRIGGER trg_check_user_active
ON subscription INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN [user] u ON i.user_id = u.user_id
        WHERE u.account_status = 'inactive'
    )
    BEGIN RAISERROR('Cannot create subscription: User is inactive.', 16, 1); RETURN; END
    INSERT INTO subscription (user_id, plan_id, start_date, end_date, status)
    SELECT user_id, plan_id, start_date, end_date, status FROM inserted;
END;
GO

CREATE TRIGGER trg_activate_subscription
ON payment AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    UPDATE s SET s.status = 'active'
    FROM subscription s
    JOIN inserted i ON s.subscription_id = i.subscription_id
    WHERE i.payment_status = 'successful';
END;
GO

CREATE TRIGGER trg_log_cancellation
ON subscription AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO SubscriptionLog (subscription_id, old_status, new_status)
    SELECT d.subscription_id, d.status, i.status
    FROM deleted d JOIN inserted i ON d.subscription_id = i.subscription_id
    WHERE d.status <> i.status AND i.status = 'cancelled';
END;
GO

CREATE TRIGGER trg_validate_payment_amount
ON payment INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN subscription s ON i.subscription_id = s.subscription_id
        JOIN [plan] p ON s.plan_id = p.plan_id
        WHERE i.amount < p.price
    )
    BEGIN RAISERROR('Payment amount cannot be less than the plan price.', 16, 1); RETURN; END
    INSERT INTO payment (subscription_id, amount, payment_date, payment_method, payment_status)
    SELECT subscription_id, amount, payment_date, payment_method, payment_status FROM inserted;
END;
GO

PRINT 'Triggers created successfully.';
GO


-- ================================================================
-- STEP 8: STORED PROCEDURES
-- ================================================================

CREATE OR ALTER PROCEDURE sp_RegisterUser
    @name VARCHAR(100), @email VARCHAR(100), @contact_number VARCHAR(20),
    @username VARCHAR(50), @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM [user] WHERE email = @email)
    BEGIN RAISERROR('Email already registered.', 16, 1); RETURN; END
    IF EXISTS (SELECT 1 FROM [user] WHERE username = @username)
    BEGIN RAISERROR('Username already taken.', 16, 1); RETURN; END
    INSERT INTO [user] (name, email, contact_number, username, password, account_status)
    VALUES (@name, @email, @contact_number, @username, @password, 'active');
    SELECT SCOPE_IDENTITY() AS new_user_id;
END;
GO

CREATE OR ALTER PROCEDURE sp_UpdateUserProfile
    @user_id INT, @name VARCHAR(100) = NULL,
    @email VARCHAR(100) = NULL, @contact_number VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM [user] WHERE user_id = @user_id)
    BEGIN RAISERROR('User not found.', 16, 1); RETURN; END
    IF @email IS NOT NULL AND EXISTS (
        SELECT 1 FROM [user] WHERE email = @email AND user_id <> @user_id)
    BEGIN RAISERROR('Email already in use.', 16, 1); RETURN; END
    UPDATE [user]
    SET name = ISNULL(@name, name), email = ISNULL(@email, email),
        contact_number = ISNULL(@contact_number, contact_number)
    WHERE user_id = @user_id;
    SELECT user_id, name, email, contact_number, username, account_status
    FROM [user] WHERE user_id = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE sp_DeactivateUser
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM [user] WHERE user_id = @user_id)
    BEGIN RAISERROR('User not found.', 16, 1); RETURN; END
    UPDATE subscription SET status = 'cancelled'
    WHERE user_id = @user_id AND status = 'active';
    UPDATE [user] SET account_status = 'inactive' WHERE user_id = @user_id;
    PRINT 'User ' + CAST(@user_id AS VARCHAR) + ' deactivated.';
END;
GO

CREATE OR ALTER PROCEDURE sp_AddSubscription
    @user_id INT, @plan_id INT, @start_date DATE, @end_date DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM [user] WHERE user_id = @user_id AND account_status = 'active')
    BEGIN RAISERROR('User not found or inactive.', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM [plan] WHERE plan_id = @plan_id)
    BEGIN RAISERROR('Plan not found.', 16, 1); RETURN; END
    IF @end_date <= @start_date
    BEGIN RAISERROR('end_date must be after start_date.', 16, 1); RETURN; END
    INSERT INTO subscription (user_id, plan_id, start_date, end_date, status)
    VALUES (@user_id, @plan_id, @start_date, @end_date, 'pending');
    SELECT SCOPE_IDENTITY() AS new_subscription_id;
END;
GO

CREATE OR ALTER PROCEDURE sp_CancelSubscription
    @subscription_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM subscription WHERE subscription_id = @subscription_id)
    BEGIN RAISERROR('Subscription not found.', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM subscription
                   WHERE subscription_id = @subscription_id AND status = 'active')
    BEGIN RAISERROR('Only active subscriptions can be cancelled.', 16, 1); RETURN; END
    UPDATE subscription SET status = 'cancelled' WHERE subscription_id = @subscription_id;
    PRINT 'Subscription ' + CAST(@subscription_id AS VARCHAR) + ' cancelled.';
END;
GO

CREATE OR ALTER PROCEDURE sp_RenewSubscription
    @subscription_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @plan_id  INT;
    DECLARE @duration INT;
    DECLARE @end_date DATE;
    DECLARE @status   VARCHAR(10);
    DECLARE @base     DATE;
    DECLARE @new_end  DATE;
    SELECT @plan_id = plan_id, @end_date = end_date, @status = status
    FROM subscription WHERE subscription_id = @subscription_id;
    IF @plan_id IS NULL
    BEGIN RAISERROR('Subscription not found.', 16, 1); RETURN; END
    IF @status = 'cancelled'
    BEGIN RAISERROR('Cancelled subscriptions cannot be renewed.', 16, 1); RETURN; END
    SELECT @duration = duration FROM [plan] WHERE plan_id = @plan_id;
    SET @base    = CASE WHEN @end_date < CAST(GETDATE() AS DATE)
                        THEN CAST(GETDATE() AS DATE) ELSE @end_date END;
    SET @new_end = DATEADD(DAY, @duration, @base);
    UPDATE subscription SET end_date = @new_end, status = 'active'
    WHERE subscription_id = @subscription_id;
    SELECT subscription_id, status, end_date AS new_end_date
    FROM subscription WHERE subscription_id = @subscription_id;
END;
GO

CREATE OR ALTER PROCEDURE sp_UpgradeSubscription
    @subscription_id INT, @new_plan_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @current_plan_id INT;
    DECLARE @start_date      DATE;
    DECLARE @new_duration    INT;
    SELECT @current_plan_id = plan_id, @start_date = start_date
    FROM subscription WHERE subscription_id = @subscription_id AND status = 'active';
    IF @current_plan_id IS NULL
    BEGIN RAISERROR('Active subscription not found.', 16, 1); RETURN; END
    IF @current_plan_id = @new_plan_id
    BEGIN RAISERROR('New plan must differ from current plan.', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM [plan] WHERE plan_id = @new_plan_id)
    BEGIN RAISERROR('New plan not found.', 16, 1); RETURN; END
    SELECT @new_duration = duration FROM [plan] WHERE plan_id = @new_plan_id;
    UPDATE subscription
    SET plan_id = @new_plan_id, end_date = DATEADD(DAY, @new_duration, @start_date)
    WHERE subscription_id = @subscription_id;
    SELECT subscription_id, plan_id AS new_plan_id, start_date, end_date, status
    FROM subscription WHERE subscription_id = @subscription_id;
END;
GO

CREATE OR ALTER PROCEDURE sp_ProcessPayment
    @subscription_id INT, @amount DECIMAL(10,2),
    @payment_method VARCHAR(50), @payment_status VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    IF @payment_status NOT IN ('successful','pending','failed')
    BEGIN RAISERROR('Invalid payment_status.', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM subscription WHERE subscription_id = @subscription_id)
    BEGIN RAISERROR('Subscription not found.', 16, 1); RETURN; END
    IF @amount <= 0
    BEGIN RAISERROR('Amount must be greater than zero.', 16, 1); RETURN; END
    INSERT INTO payment (subscription_id, amount, payment_date, payment_method, payment_status)
    VALUES (@subscription_id, @amount, CAST(GETDATE() AS DATE), @payment_method, @payment_status);
    SELECT SCOPE_IDENTITY() AS new_payment_id;
END;
GO

CREATE OR ALTER PROCEDURE sp_GetUserSubscriptions
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM [user] WHERE user_id = @user_id)
    BEGIN RAISERROR('User not found.', 16, 1); RETURN; END
    SELECT s.subscription_id, u.name AS user_name, u.email, p.plan_name, p.price,
           s.start_date, s.end_date, s.status,
           DATEDIFF(DAY, CAST(GETDATE() AS DATE), s.end_date) AS days_remaining
    FROM subscription s
    JOIN [user] u ON s.user_id = u.user_id
    JOIN [plan] p ON s.plan_id = p.plan_id
    WHERE s.user_id = @user_id ORDER BY s.start_date DESC;
END;
GO

CREATE OR ALTER PROCEDURE sp_GetPaymentHistory
    @subscription_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM subscription WHERE subscription_id = @subscription_id)
    BEGIN RAISERROR('Subscription not found.', 16, 1); RETURN; END
    SELECT pay.payment_id, pay.subscription_id, u.name AS user_name, pl.plan_name,
           pay.amount, pay.payment_date, pay.payment_method, pay.payment_status
    FROM payment pay
    JOIN subscription s ON pay.subscription_id = s.subscription_id
    JOIN [user] u ON s.user_id = u.user_id
    JOIN [plan] pl ON s.plan_id = pl.plan_id
    WHERE pay.subscription_id = @subscription_id ORDER BY pay.payment_date DESC;
END;
GO

CREATE OR ALTER PROCEDURE sp_GetRevenueByPlan
    @start_date DATE = NULL, @end_date DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @start_date = ISNULL(@start_date, '2000-01-01');
    SET @end_date   = ISNULL(@end_date,   CAST(GETDATE() AS DATE));
    SELECT pl.plan_name, COUNT(pay.payment_id) AS total_payments,
           SUM(pay.amount) AS total_revenue, AVG(pay.amount) AS avg_payment,
           MIN(pay.payment_date) AS first_payment_date, MAX(pay.payment_date) AS last_payment_date
    FROM payment pay
    JOIN subscription s ON pay.subscription_id = s.subscription_id
    JOIN [plan] pl ON s.plan_id = pl.plan_id
    WHERE pay.payment_status = 'successful'
      AND pay.payment_date BETWEEN @start_date AND @end_date
    GROUP BY pl.plan_name ORDER BY total_revenue DESC;
END;
GO

CREATE OR ALTER PROCEDURE sp_GetActiveDiscountsForPlan
    @plan_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM [plan] WHERE plan_id = @plan_id)
    BEGIN RAISERROR('Plan not found.', 16, 1); RETURN; END
    SELECT d.discount_id, d.code, d.description, d.discount_percentage,
           d.start_date, d.end_date, pl.plan_name, pl.price AS original_price,
           ROUND(pl.price * (1 - d.discount_percentage / 100.0), 2) AS discounted_price
    FROM discount d JOIN [plan] pl ON d.plan_id = pl.plan_id
    WHERE d.plan_id = @plan_id
      AND CAST(GETDATE() AS DATE) BETWEEN d.start_date AND d.end_date
    ORDER BY d.discount_percentage DESC;
END;
GO

PRINT 'Stored procedures created successfully.';
GO


-- ================================================================
-- STEP 9: ACCESS CONTROL (DCL)
-- ================================================================

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'login_admin')
    CREATE LOGIN login_admin    WITH PASSWORD = 'Admin@Secure123!';
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'login_analyst')
    CREATE LOGIN login_analyst  WITH PASSWORD = 'Analyst@Secure123!';
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'login_app_user')
    CREATE LOGIN login_app_user WITH PASSWORD = 'AppUser@Secure123!';
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'login_support')
    CREATE LOGIN login_support  WITH PASSWORD = 'Support@Secure123!';
GO

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'db_admin_user')
    CREATE USER db_admin_user    FOR LOGIN login_admin;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'db_analyst_user')
    CREATE USER db_analyst_user  FOR LOGIN login_analyst;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'db_app_user')
    CREATE USER db_app_user      FOR LOGIN login_app_user;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'db_support_user')
    CREATE USER db_support_user  FOR LOGIN login_support;
GO

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'role_admin'    AND type = 'R') CREATE ROLE role_admin;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'role_analyst'  AND type = 'R') CREATE ROLE role_analyst;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'role_app_user' AND type = 'R') CREATE ROLE role_app_user;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'role_support'  AND type = 'R') CREATE ROLE role_support;
GO

ALTER ROLE role_admin    ADD MEMBER db_admin_user;
ALTER ROLE role_analyst  ADD MEMBER db_analyst_user;
ALTER ROLE role_app_user ADD MEMBER db_app_user;
ALTER ROLE role_support  ADD MEMBER db_support_user;
GO

-- role_admin: full access
GRANT SELECT, INSERT, UPDATE, DELETE ON [user]          TO role_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON [plan]          TO role_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON discount        TO role_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON subscription    TO role_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON payment         TO role_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON SubscriptionLog TO role_admin;
GRANT SELECT ON vw_active_subscriptions       TO role_admin;
GRANT SELECT ON vw_subscription_payments      TO role_admin;
GRANT SELECT ON vw_revenue_per_plan           TO role_admin;
GRANT SELECT ON vw_payments_with_discount     TO role_admin;
GRANT SELECT ON vw_expiring_subscriptions     TO role_admin;
GRANT SELECT ON vw_subscription_status_counts TO role_admin;
GRANT EXECUTE ON sp_RegisterUser              TO role_admin;
GRANT EXECUTE ON sp_UpdateUserProfile         TO role_admin;
GRANT EXECUTE ON sp_DeactivateUser            TO role_admin;
GRANT EXECUTE ON sp_AddSubscription           TO role_admin;
GRANT EXECUTE ON sp_CancelSubscription        TO role_admin;
GRANT EXECUTE ON sp_RenewSubscription         TO role_admin;
GRANT EXECUTE ON sp_UpgradeSubscription       TO role_admin;
GRANT EXECUTE ON sp_ProcessPayment            TO role_admin;
GRANT EXECUTE ON sp_GetUserSubscriptions      TO role_admin;
GRANT EXECUTE ON sp_GetPaymentHistory         TO role_admin;
GRANT EXECUTE ON sp_GetRevenueByPlan          TO role_admin;
GRANT EXECUTE ON sp_GetActiveDiscountsForPlan TO role_admin;
GO

-- role_analyst: read-only + reporting procedures
GRANT SELECT ON [user]          TO role_analyst;
GRANT SELECT ON [plan]          TO role_analyst;
GRANT SELECT ON discount        TO role_analyst;
GRANT SELECT ON subscription    TO role_analyst;
GRANT SELECT ON payment         TO role_analyst;
GRANT SELECT ON SubscriptionLog TO role_analyst;
GRANT SELECT ON vw_active_subscriptions       TO role_analyst;
GRANT SELECT ON vw_subscription_payments      TO role_analyst;
GRANT SELECT ON vw_revenue_per_plan           TO role_analyst;
GRANT SELECT ON vw_payments_with_discount     TO role_analyst;
GRANT SELECT ON vw_expiring_subscriptions     TO role_analyst;
GRANT SELECT ON vw_subscription_status_counts TO role_analyst;
GRANT EXECUTE ON sp_GetUserSubscriptions      TO role_analyst;
GRANT EXECUTE ON sp_GetPaymentHistory         TO role_analyst;
GRANT EXECUTE ON sp_GetRevenueByPlan          TO role_analyst;
GRANT EXECUTE ON sp_GetActiveDiscountsForPlan TO role_analyst;
GO

-- role_app_user: views + all procedures, no direct table access
GRANT SELECT ON vw_active_subscriptions       TO role_app_user;
GRANT SELECT ON vw_subscription_payments      TO role_app_user;
GRANT SELECT ON vw_revenue_per_plan           TO role_app_user;
GRANT SELECT ON vw_payments_with_discount     TO role_app_user;
GRANT SELECT ON vw_expiring_subscriptions     TO role_app_user;
GRANT SELECT ON vw_subscription_status_counts TO role_app_user;
GRANT EXECUTE ON sp_RegisterUser              TO role_app_user;
GRANT EXECUTE ON sp_UpdateUserProfile         TO role_app_user;
GRANT EXECUTE ON sp_DeactivateUser            TO role_app_user;
GRANT EXECUTE ON sp_AddSubscription           TO role_app_user;
GRANT EXECUTE ON sp_CancelSubscription        TO role_app_user;
GRANT EXECUTE ON sp_RenewSubscription         TO role_app_user;
GRANT EXECUTE ON sp_UpgradeSubscription       TO role_app_user;
GRANT EXECUTE ON sp_ProcessPayment            TO role_app_user;
GRANT EXECUTE ON sp_GetUserSubscriptions      TO role_app_user;
GRANT EXECUTE ON sp_GetPaymentHistory         TO role_app_user;
GRANT EXECUTE ON sp_GetRevenueByPlan          TO role_app_user;
GRANT EXECUTE ON sp_GetActiveDiscountsForPlan TO role_app_user;
GO

-- role_support: limited access, no payment data
GRANT SELECT, UPDATE ON [user]       TO role_support;
GRANT SELECT         ON subscription TO role_support;
GRANT SELECT         ON [plan]       TO role_support;
GRANT SELECT ON vw_active_subscriptions       TO role_support;
GRANT SELECT ON vw_expiring_subscriptions     TO role_support;
GRANT SELECT ON vw_subscription_status_counts TO role_support;
GRANT EXECUTE ON sp_GetUserSubscriptions      TO role_support;
GRANT EXECUTE ON sp_UpdateUserProfile         TO role_support;
GRANT EXECUTE ON sp_CancelSubscription        TO role_support;
GRANT EXECUTE ON sp_RenewSubscription         TO role_support;
DENY SELECT ON payment         TO role_support;
DENY SELECT ON SubscriptionLog TO role_support;
GO

PRINT 'Access control configured successfully.';
GO


-- ================================================================
-- STEP 10: POST-DEPLOYMENT VALIDATION
-- Run these queries to confirm everything deployed correctly.
-- ================================================================

-- Confirm all tables exist with correct row counts
SELECT
    t.name              AS table_name,
    p.rows              AS row_count
FROM sys.tables t
JOIN sys.partitions p ON t.object_id = p.object_id
WHERE p.index_id IN (0, 1)
ORDER BY t.name;

-- Confirm all views exist
SELECT name AS view_name, create_date
FROM sys.views
ORDER BY name;

-- Confirm all indexes exist
SELECT
    i.name              AS index_name,
    t.name              AS table_name,
    i.type_desc         AS index_type
FROM sys.indexes i
JOIN sys.tables t ON i.object_id = t.object_id
WHERE i.name IS NOT NULL
ORDER BY t.name, i.name;

-- Confirm all triggers exist
SELECT
    t.name              AS trigger_name,
    o.name              AS on_table,
    t.is_disabled
FROM sys.triggers t
JOIN sys.objects o ON t.parent_id = o.object_id
ORDER BY o.name;

-- Confirm all stored procedures exist
SELECT name AS procedure_name, create_date
FROM sys.procedures
WHERE name LIKE 'sp_%'
ORDER BY name;

-- Confirm all roles and users exist
SELECT
    pr.name             AS principal_name,
    pr.type_desc        AS principal_type
FROM sys.database_principals pr
WHERE pr.type IN ('R','S','U')
  AND pr.name NOT LIKE '##%'
  AND pr.name NOT IN ('guest','INFORMATION_SCHEMA','sys','dbo','public')
ORDER BY pr.type_desc, pr.name;

-- Final row count summary
SELECT 'Users'         AS [table], COUNT(*) AS records FROM [user]
UNION ALL
SELECT 'Plans',                     COUNT(*) FROM [plan]
UNION ALL
SELECT 'Discounts',                 COUNT(*) FROM discount
UNION ALL
SELECT 'Subscriptions',             COUNT(*) FROM subscription
UNION ALL
SELECT 'Payments',                  COUNT(*) FROM payment
UNION ALL
SELECT 'SubscriptionLog',           COUNT(*) FROM SubscriptionLog;
GO

PRINT '================================================';
PRINT 'Deployment of subscription_system complete.';
PRINT '================================================';
GO