-- Run with sqlcmd -b -i postgres-ms/tests/tds_smoke.sql against a
-- provisioned disposable Babelfish database, never against production.
SELECT @@VERSION AS server_version;
GO
DECLARE @value tinyint = 255;
IF @value <> 255
    RAISERROR ('tinyint check failed', 16, 1);
IF LEN('abc   ') <> 3
    RAISERROR ('LEN check failed', 16, 1);
IF DATALENGTH(N'abc') <> 6
    RAISERROR ('Unicode DATALENGTH check failed', 16, 1);
IF NEWID() IS NULL
    RAISERROR ('NEWID check failed', 16, 1);
GO
CREATE TABLE #pm_smoke (id int IDENTITY(1,1), name nvarchar(50));
INSERT INTO #pm_smoke(name) VALUES (N'one'), (N'two');
BEGIN TRANSACTION;
INSERT INTO #pm_smoke(name) VALUES (N'three');
ROLLBACK TRANSACTION;
IF (SELECT COUNT(*) FROM #pm_smoke) <> 2
    RAISERROR ('Rollback check failed', 16, 1);
SELECT TOP (1) id, name FROM #pm_smoke ORDER BY id;
DROP TABLE #pm_smoke;
GO
