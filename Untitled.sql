/*
================================================================================
DBT PROJECT CREATION PRIVILEGE CHECK
================================================================================

PURPOSE:
  Verify if the current role has privileges to create DBT projects in the 
  COMMON.PUBLIC schema by checking:
  1. Schema-level privileges (USAGE, OWNERSHIP)
  2. Existing DBT projects in the schema
  3. Specific grants on the schema (account roles AND database roles)
  4. Database roles granted to your account role
  5. Role hierarchy (if using SYSADMIN or inherited roles)

PRIVILEGE REQUIREMENTS TO CREATE DBT PROJECTS:
  - USAGE privilege on the database (COMMON)
  - USAGE privilege on the schema (COMMON.PUBLIC)
  - CREATE DBT PROJECT privilege on the schema (or OWNERSHIP)
  - Can be granted directly to account role OR via database role

HOW TO INTERPRET RESULTS:
  - SHOW TERSE SCHEMAS: Verifies you can see schemas and their privileges
  - SHOW DBT PROJECTS: Lists existing DBT projects (confirms schema accessibility)
  - SHOW GRANTS ON SCHEMA: Shows all roles with privileges on the schema
    * Look for "CREATE DBT PROJECT" or "OWNERSHIP" granted to:
      - Your account role (granted_to = 'ROLE')
      - A database role (granted_to = 'DATABASE_ROLE')
  - SHOW GRANTS TO ROLE: Shows database roles granted to your account role
    * Look for database roles that appear in the schema grants above
  - SHOW GRANTS TO DATABASE ROLE: Shows what privileges the database role has
  - IS_ROLE_IN_SESSION: Checks if you're using SYSADMIN or inheriting from it

DATABASE ROLE INHERITANCE:
  Database roles can't be granted directly to users or other database roles.
  They must be granted to account roles first:
    1. Database role gets privilege: GRANT CREATE DBT PROJECT ON SCHEMA ... TO DATABASE ROLE db_role;
    2. Database role granted to account role: GRANT DATABASE ROLE db_role TO ROLE account_role;
    3. User can then use account_role to access privilege

NEXT STEPS IF PRIVILEGES MISSING:
  1. Contact schema owner to grant: GRANT CREATE DBT PROJECT ON SCHEMA COMMON.PUBLIC TO ROLE <your_role>;
  2. Verify database USAGE: SHOW GRANTS ON DATABASE COMMON;
  3. Check role hierarchy: SHOW GRANTS TO ROLE <your_role>;
  4. Check database roles: Look for DATABASE_ROLE in grants and verify they're granted to your role

================================================================================
*/

-- Step 1: Check all schemas in COMMON database with USAGE and OWNERSHIP privileges
-- This verifies which schemas you can access and their privilege status
SHOW TERSE SCHEMAS IN "COMMON" WITH PRIVILEGES USAGE, OWNERSHIP;

-- Step 2: Filter for schemas starting with 'public' (case-insensitive pattern match)
-- Confirms the PUBLIC schema exists and you have visibility to it
SHOW TERSE SCHEMAS LIKE 'public%' IN "COMMON" WITH PRIVILEGES USAGE, OWNERSHIP;

-- Step 3: List all DBT projects within COMMON.PUBLIC schema
-- If this succeeds, you have at least USAGE on the schema
-- If it fails with "does not exist or not authorized", you lack USAGE privilege
SHOW DBT PROJECTS IN SCHEMA IDENTIFIER('COMMON.PUBLIC');

-- Step 4: Display all grants on COMMON.PUBLIC schema
-- Look for rows where:
--   - privilege = 'CREATE DBT PROJECT' OR 'OWNERSHIP'
--   - granted_to = 'ROLE' and grantee_name = your current role
--   - granted_to = 'DATABASE_ROLE' (then check if that database role is granted to you in Step 5)
-- This shows BOTH account role grants and database role grants

SHOW GRANTS ON SCHEMA IDENTIFIER('"DBT_PRIV_TEST_DB"."DBT_PROJECTS"') ->>
SELECT * rename "grantee_name" as grantee_name FROM $1 WHERE "privilege" in ('CREATE DBT PROJECT') and "granted_to" = 'DATABASE_ROLE';


SHOW GRANTS OF DATABASE ROLE DBT_PROJECTS;





SELECT IS_DATABASE_ROLE_IN_SESSION('DBT_PRIV_TEST_DB.DBT_PROJECTS');


-- Step 5: Check what roles (account and database) are granted to your current role
-- Look for rows where:
--   - granted_on = 'DATABASE_ROLE' (these are database roles)
--   - Compare "name" column with database roles found in Step 4
-- This shows if you inherit CREATE DBT PROJECT via database role
SHOW GRANTS TO ROLE ACCOUNTADMIN;

-- Step 6 (Optional): If you found database roles in Step 4, check their privileges
-- Replace COMMON.DB_ROLE_NAME with actual database role name from Step 4
-- SHOW GRANTS TO DATABASE ROLE IDENTIFIER('COMMON.DB_ROLE_NAME');

-- Step 7: Check if SYSADMIN role is active in current session
-- SYSADMIN often inherits privileges from other roles
-- Returns TRUE if SYSADMIN is your current or secondary role
-- Note: This only checks ACCOUNT roles, not DATABASE roles
CALL IS_ROLE_IN_SESSION('SYSADMIN');



