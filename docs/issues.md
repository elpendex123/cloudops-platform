# Issues Encountered and Resolutions

## Issue 1: Data.sql Importing Duplicate Rows

**Problem:**
The database had 286 entries instead of the expected 100. Each time the application restarted, `data.sql` appended 100 new rows instead of replacing them.

**Cause:**
`INSERT IGNORE` only prevents duplicates based on primary key or unique constraints. Since the `id` column is auto-generated, each restart created new rows with new IDs.

**Resolution:**
Added `TRUNCATE TABLE task;` at the beginning of `data.sql` to clear the table before inserting fresh data.

```sql
TRUNCATE TABLE task;

INSERT INTO task (title, description, assignee) VALUES
...
```

---

## Issue 2: Docker Compose ContainerConfig Error

**Problem:**
When running `docker-compose up -d --build app`, the build succeeded but container recreation failed with:
```
ERROR: for cloudops-app  'ContainerConfig'
KeyError: 'ContainerConfig'
```

**Cause:**
A known bug in docker-compose 1.29.2 with stale container metadata when trying to recreate containers.

**Resolution:**
Run a full down/up cycle instead of just rebuilding the app:
```bash
docker-compose down
docker-compose up -d
```

---

## Issue 3: GitHub Authentication Failed

**Problem:**
Pushing to GitHub with HTTPS failed:
```
remote: Invalid username or token. Password authentication is not supported for Git operations.
```

**Cause:**
GitHub no longer supports password authentication for Git operations.

**Resolution:**
Switched to SSH authentication:
1. Verified existing SSH key at `~/.ssh/id_rsa.pub`
2. Confirmed key was already added to GitHub
3. Changed remote URL from HTTPS to SSH:
```bash
git remote set-url origin git@github.com:elpendex123/cloudops-platform.git
```

---

## Issue 4: Missing 100th Database Entry

**Problem:**
After fixing the truncate issue, database only had 99 rows instead of 100.

**Cause:**
Original `data.sql` only contained 99 INSERT values, not 100.

**Resolution:**
Added the 100th entry:
```sql
('Sprint retrospective', 'Conduct team retrospective for sprint review', 'Alice');
```
