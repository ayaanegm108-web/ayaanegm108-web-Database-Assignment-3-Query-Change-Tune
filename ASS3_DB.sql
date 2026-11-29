--############################################## Task 1 
SELECT Top(100)
		StudentId  ,
		CurrencyCode,
		TotalAmount,
		PaidAmount,
		TotalAmount - PaidAmount AS Remained_Amount,
		DATEDIFF(DAY,DueAtUtc,SYSDATETIME()) AS Late_Days,
		DueAtUtc,
		case 
		when TotalAmount - PaidAmount >10000 or DATEDIFF(DAY,DueAtUtc,SYSDATETIME()) > 60 
		THEN 'Urgent'
		when DATEDIFF(DAY,DueAtUtc,SYSDATETIME())>30
		THEN 'Medium'
		ELSE 'Low'
		END AS Priority
INTO #OverdueInvoices   --<=Temp table = for this session only
FROM finance.Invoices
where DueAtUtc < SYSUTCDATETIME()   AND TotalAmount - PaidAmount >0  -- اليوم عدي ولسه عليه فلوس


--Run
---------------------
SELECT TOP (100) * 
FROM #OverdueInvoices
ORDER BY Remained_Amount desc, Late_Days desc
GO
-------------------



--############################################## Task2 
--2.1
INSERT INTO academic.Departments(Code,Name,Description)
VALUES('DSAI','Data Science & Artificial Intelligence')


--2.2
INSERT INTO academic.Courses(DepartmentId,Code,Title,CreditHours,PassingScore)
VALUES((SELECT Id FROM academic.Departments WHERE Code = N'DSAI'),
'DSAI-101',
'Introduction to Data Analysis',
3,60,0) -- writing DepartmentId is not professional =>do a subquery instead 

--2.3
SELECT TermCode, Name, StartDate, EndDate,  --=>اتعرفي علي شكل الداتا الاول  
       RegistrationStartDate, RegistrationEndDate, Status
FROM delivery.AcademicTerms
ORDER BY StartDate;
GO


SELECT DISTINCT Status FROM communication.Announcements;
INSERT INTO delivery.AcademicTerms --==>جبته منين=>The Summer 2027 term: classes from 15 June to 31 August 2027,
									--registration from 1 May to 10 June 2027
									--status=> 1=> مستقبليا هيفتح
									         --2=> التسجيل مفتوح حاليا لكن الدراسه مبدأتش
									         --3=>الدراسه بدأت
									
    (AcademicYear, TermCode, Name, StartDate, EndDate,
     RegistrationStartDate, RegistrationEndDate, Status)
VALUES
    (2027, 'SUM2027', N'Summer 2027',
     '2027-06-15', '2027-08-31',
     '2027-05-01', '2027-06-10',
     1);

GO

-- run
SELECT AcademicYear, TermCode, Name, StartDate, EndDate,
       RegistrationStartDate, RegistrationEndDate, Status
FROM delivery.AcademicTerms
WHERE AcademicYear = 2027
ORDER BY StartDate;

-- run
SELECT AcademicYear, TermCode, Name, StartDate, EndDate,
       RegistrationStartDate, RegistrationEndDate, Status
FROM delivery.AcademicTerms
WHERE AcademicYear = 2027
ORDER BY StartDate;


--2.4
SELECT CreatedAtUtc
FROM [identity].Users

INSERT INTO communication.Announcements  -- <=An announcement to all students that Summer 2027 registration opens on 1 May
    (SectionId, Title, Body, PublishedAtUtc, CreatedByUserId, Status)
VALUES
    (NULL,   -- NULL <= لكل الطلاب مش سكشن معين 
     N'Summer 2027 registration opens on 1 May',
     N'Registration for the Summer 2027 term opens on 1 May 2027',
     SYSUTCDATETIME(),
     (SELECT TOP (1) Id FROM [identity].Users ORDER BY Id),          -- CreatedByUserId =not null => ههحط اول هي وخلاص
     1);
GO

--run
SELECT TOP (100) * 
FROM communication.Announcements
ORDER BY PublishedAtUtc desc

--2.5
SELECT *    --To see the structure or format of data
FROM [identity].Roles

INSERT INTO [identity].Roles(Code,Name)
VALUES (N'TEACHING_ASSISTANT', N'Teaching Assistants')
Go


--############################################## Task 3
--not depend on any single table=> i think it means using a sequence

SELECT InvoiceNumber --running=>DT-2027-84939-12
FROM finance.Invoices 
ORDER BY Id DESC;


--3.1
DECLARE @Start BIGINT = ISNULL((SELECT MAX(CAST(SUBSTRING(InvoiceNumber, 9, CHARINDEX('-', InvoiceNumber, 9) - 9) AS BIGINT)) --=> حسب كلام شات فالمفروض اول حاجه نجيب اخر رقم 
FROM finance.Invoices
WHERE InvoiceNumber LIKE N'DT-[0-9][0-9][0-9][0-9]-[0-9]%-%'), 0) + 1; --=> like مش حلوه لة حاجه معقده جربي ال regex
															           --running result=>84989
--2) انشاء ال seq
DECLARE @Sql NVARCHAR(MAX) = N'     
CREATE SEQUENCE finance.InvoiceNumberSeq
    AS BIGINT
    START WITH ' + CAST(@Start AS NVARCHAR(20)) + N'
    INCREMENT BY 1
    MINVALUE 1
    NO CYCLE
    CACHE 50;';
EXEC sys.sp_executesql @Sql;
GO
--3) الزبط 
ALTER TABLE finance.Invoices
ADD CONSTRAINT DF_Invoices_InvoiceNumber
DEFAULT (N'DT-' + CAST(YEAR(SYSUTCDATETIME()) AS NVARCHAR(4)) + N'-'
         + RIGHT(N'000000' + CAST(NEXT VALUE FOR finance.InvoiceNumberSeq AS NVARCHAR(20)), 6))
FOR InvoiceNumber;
GO


-- 3.2
INSERT INTO finance.Invoices
    (StudentId, TermId, CurrencyCode, IssuedAtUtc, DueAtUtc, TotalAmount, PaidAmount, Status)
VALUES
    (
     (SELECT TOP (1) Id FROM [identity].StudentProfiles ORDER BY Id),
     (SELECT TOP (1) Id FROM delivery.AcademicTerms WHERE Status = 3),
     N'EGP', SYSUTCDATETIME(), DATEADD(DAY, 30, SYSUTCDATETIME()),
     4500,
     0,
     1);  
GO


SELECT TOP (1) * FROM finance.Invoices ORDER BY Id DESC;
GO --146802	DT-2026-084990	1	5	EGP	2026-11-27 20:15:15	2026-12-27 20:15:15	4500.00	0.00	2026-11-27 20:15:15	0x0000000000364A71	1


--3.3 => Red Flaaag
--the number token will be cancelled and no body will take it 
--For example if that number was 5 and the transaction was cancelled so 5 will be lost and the next one will be 6

-- test it
BEGIN TRANSACTION;

SELECT NEXT VALUE FOR finance.InvoiceNumberSeq AS TakenInsideTransaction; --84991

ROLLBACK TRANSACTION;--cancell

SELECT NEXT VALUE FOR finance.InvoiceNumberSeq AS NextAfterRollback;      --84992


--#######################################################Task 4

--new term=> same sections as our most recent term
--all from fall into summer except Term is & status
SELECT *
FROM delivery.Sections
ORDER BY TermId DESC
GO

SELECT TermId, 
       Status, 
       COUNT(*) AS Cnt --=> بالنسبالي دا بيمثل عدد السيكشنز عشان عامل group by
FROM delivery.Sections
GROUP BY TermId, Status
ORDER BY TermId, Status; -- Fall 2026 =>1270 
GO

SELECT Id,
       TermCode, 
       Name, 
       StartDate 
FROM delivery.AcademicTerms 
ORDER BY StartDate DESC; -- اخر اتنين الصيف ثم الخريف

DECLARE @SummerTermId INT =
    (SELECT Id FROM delivery.AcademicTerms WHERE AcademicYear = 2027 AND TermCode = 'SUMMER');-- جبنا الداتا القديمه اللي هناخدها كوبي

DECLARE @SourceTermId INT =
    (SELECT TOP (1) Id
     FROM delivery.AcademicTerms
     WHERE StartDate <= CAST(SYSUTCDATETIME() AS DATE)
     ORDER BY StartDate DESC); --بجيب المكان اللي هلزق فيه

INSERT INTO delivery.Sections (CourseId, TermId       , SectionCode, Capacity, Location, DeliveryMode, Status)
SELECT                         CourseId, @SummerTermId, SectionCode, Capacity, Location, DeliveryMode,   2                                 -- غيّرها حسب نتيجة فحص الـ Status
FROM delivery.Sections
WHERE TermId = @SourceTermId;

SELECT @@ROWCOUNT AS RowsCopied;--1270=>done

-- run

SELECT *
FROM delivery.Sections
WHERE TermId = @SummerTermId
ORDER BY CourseId, SectionCode;
GO

--##############################################################Task 5

--5.1
SELECT Code AS [Course Code], --=> green flag
       Title AS [Course Title],
       CreditHours AS [Credits]

FROM academic.Courses
ORDER BY CreditHours DESC ,Title asc
Go

--5.2 random 
SELECT TOP(5)   Id,
                UserId,
                StudentNumber
FROM [identity].StudentProfiles
ORDER BY NEWID();

-- 5.3
SELECT Email
FROM [identity].Users
where Email like N' %' OR Email like N'% ';


--5.4
SELECT Email
FROM [identity].Users -- N'DT-[0-9][0-9][0-9][0-9]-[0-9]%-%'
WHERE Email COLLATE Latin1_General_CS_AS like '%[A-Z]%'   -- فيها مشكله<=Search

SELECT Email
FROM [identity].Users -- N'DT-[0-9][0-9][0-9][0-9]-[0-9]%-%'
WHERE Email COLLATE Latin1_General_100_BIN2 like '%[A-Z]%'   -- شغاله

--5.5
SELECT Email
FROM [identity].Users
WHERE Email NOT LIKE '%@%' 
OR Email LIKE '@%' 
OR Email NOT LIKE '%@%.%'

--5.6 => عايز جزء الايميل اللي بعد ال @
SELECT DISTINCT
       LOWER(SUBSTRING(Email, CHARINDEX(N'@', Email) + 1, 320)) AS Provider
FROM [identity].Users
WHERE Email LIKE N'%@%'
ORDER BY Provider;

--something is wrong in data --ااااااه ياني
SELECT id ,
       LastLoginAtUtc
FROM [identity].Users
ORDER BY LastLoginAtUtc DESC

SELECT LastLoginAtUtc
FROM [identity].Users
where LastLoginAtUtc Is NOT NULL --NO rows!!!!!!!!!!!!!!!!!!!! how
--5.7
SELECT id ,
       CONCAT( FirstName ,LastName)AS Full_Name,
       PhoneNumber,
       LastLoginAtUtc
FROM [identity].Users
ORDER BY LastLoginAtUtc DESC

--5.8
SELECT Id,
       InvoiceId ,
       PaymentMethodId,
       Amount,
       PaidAtUtc
FROM finance.Payments
WHERE YEAR(PaidAtUtc)=2026 AND MONTH(PaidAtUtc)=10  --OR WHERE PaidAtUtc >= '2026-10-01' AND PaidAtUtc <  '2026-11-01';
ORDER BY PaidAtUtc 
GO

--5.9 <= FOCUS HERE
SELECT Id,
       InvoiceId, 
       Amount,
       PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time' AS PaidAtCairo
FROM finance.Payments
WHERE DATEPART(HOUR, PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') BETWEEN 0 AND 4; 

--5.10
SELECT sectionid,
       StartsAtUtc,
       EndsAtUtc,
       Topic
FROM attendance.AttendanceSessions
WHERE DATENAME(WEEKDAY,SessionDate) ='friday'
GO 

--5.11
SELECT id ,
       CONCAT( FirstName ,LastName)AS Full_Name,
       PhoneNumber
FROM [identity].Users
where PhoneNumber like '+201[0,2,5,1]%'

--5.12
SELECT CONCAT(
             LEFT(PhoneNumber, 2),
             REPLICATE('*', LEN(PhoneNumber) - 4),
             RIGHT(PhoneNumber, 2) )AS Masked_Phone
             
FROM [identity].Users

  -- 5.13=> HORRIBLE ONE
SELECT InvoiceNumber,
       TRY_CAST(
           SUBSTRING(
               RIGHT(InvoiceNumber, CHARINDEX(N'-', REVERSE(InvoiceNumber)) - 1),
               NULLIF(PATINDEX(N'%[0-9]%',
                       RIGHT(InvoiceNumber, CHARINDEX(N'-', REVERSE(InvoiceNumber)) - 1)), 0),
               20)
           AS BIGINT) AS RunningNumber
FROM finance.Invoices
WHERE InvoiceNumber LIKE N'%-%'
ORDER BY RunningNumber;
GO


--5.14
SELECT * 
FROM content.Lessons


SELECT Id, 
       Title,
       CASE WHEN EstimatedMinutes IS NULL THEN N'Not set'
            ELSE CONCAT(EstimatedMinutes / 60, N' h ', EstimatedMinutes % 60, N' min')
       END AS LessonLength
FROM content.Lessons;
GO

--5.15

SELECT *
FROM communication.Announcements
WHERE Body like N'%[%]%'

--5.16
SELECT distinct TOP(5) WITH TIES InvoiceNumber, TotalAmount, CurrencyCode    --=>بترتب علي مستوي القيم مش العدد يعني هتجيب اعلي 5 قيم بتكراراتهم 
FROM finance.Invoices
ORDER BY TotalAmount DESC

GO
--test
SELECT DISTINCT TotalAmount
FROM finance.Invoices
ORDER BY TotalAmount DESC

--5.17
SELECT TOP (10) PERCENT WITH TIES Id, InvoiceId, Amount --> remember it
FROM finance.Payments
ORDER BY Amount DESC;
GO

--5.18
SELECT Location 
FROM delivery.Sections
WHERE Location like 'H%' --> مفيش اصلا 


SELECT Id, CourseId, TermId, SectionCode, Location
FROM delivery.Sections
WHERE Location <> N'Hall A' OR Location IS NULL;
GO

--5.19
SELECT InvoiceNumber,
       TotalAmount-PaidAmount AS TotalOwed ,
       Case 
       WHEN (TotalAmount-PaidAmount= 0) THEN 'paid' 
       When (TotalAmount-PaidAmount= TotalAmount) THEN 'not_paid' 
       ELSE 'Partailly_paid'
       END AS paid
FROM finance.Invoices
ORDER BY TotalOwed DESC

--5.20
SELECT CONCAT(FirstName ,LastName) AS Full_Name,
       Email,
       PhoneNumber
FROM [identity].Users
ORDER BY CreatedAtUtc DESC
OFFSET 40 ROWS FETCH NEXT 20 ROWS ONLY; --=> 20 per page
GO 

--5.21 --=another red flag watch out 
-- Keyset pagination: بدل OFFSET (بيقرا ويرمي كل اللي قبله)، بنقول "ابدأ بعد آخر Id شفته"
DECLARE @LastSeenId BIGINT = 1000;      -- آخر Id ظهر في الشاشة
SELECT TOP (50) *
FROM operations.AuditLogs
WHERE Id > @LastSeenId
ORDER BY Id;
GO


--5.22
SELECT TOP(10) *  --=>Not correct => no guarantee that every time you execute it the same rows will appear=> gonna differ
FROM finance.Payments              
                                   
                                    --sol=> Use ORDER BY => same result always
--After
SELECT TOP(10)*
FROM finance.Payments
ORDER BY CreatedAtUtc DESC

--5.23
--testing 
SELECT DISTINCT TOP(10) *
FROM content.Lessons
WHERE len(Title)>40  --=> NO data!!!!!!!!

--Query 
SELECT TOP (10)
       UPPER(LTRIM(RTRIM(Title))) AS LessonTitle,--=> trim  عشان المسافات الزياده \\\ UPPER=> capital letters
       LEN(UPPER(LTRIM(RTRIM(Title)))) AS TitleLength,
       CASE WHEN MAX(EstimatedMinutes) IS NULL THEN N'not_set'
            WHEN MAX(EstimatedMinutes) <= 15 THEN N'quick'
            WHEN MAX(EstimatedMinutes) <= 45 THEN N'standard'
            ELSE N'long' 
            END AS LessonType
FROM content.Lessons
WHERE IsPublished = 1  --منشوره بس 
      AND 
      LEN(LTRIM(RTRIM(Title))) > 40
GROUP BY UPPER(LTRIM(RTRIM(Title)))
ORDER BY TitleLength DESC, LessonTitle;
GO


--5.24
SELECT TOP (12)
       CONVERT(CHAR(7), DueAtUtc, 126) AS DueMonth,--=>
       CurrencyCode,
       CASE WHEN PaidAmount > 0 THEN N'Partially_paid' 
       ELSE N'Not_paid' 
       END AS PaymentState,
       COUNT(*) AS InvoiceCount,
       SUM(TotalAmount - PaidAmount) AS TotalOwed
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount
GROUP BY CONVERT(CHAR(7), DueAtUtc, 126),
         CurrencyCode,
         CASE WHEN PaidAmount > 0 THEN N'Partially_paid' 
         ELSE N'Not_paid' 
         END
ORDER BY DueMonth DESC, CurrencyCode, PaymentState;
GO


---######################################################## Task6

SELECT TOP (15)
       i.InvoiceNumber, --select
       sp.StudentNumber,
       i.TotalAmount - i.PaidAmount AS Remaining,
CASE WHEN i.DueAtUtc < DATEADD(DAY, -60, SYSUTCDATETIME()) THEN 'Urgent' 
ELSE 'Normal' END 
AS Urgency
FROM finance.Invoices AS i --clustered index scan
INNER JOIN [identity].StudentProfiles AS sp ON sp.Id = i.StudentId
WHERE i.PaidAmount < i.TotalAmount
AND i.DueAtUtc < SYSUTCDATETIME()
ORDER BY Remaining DESC;--sort


--
/* exepectation
1) clustered index scan => Invoices
2)  clustered index scan =>StudentProfiles =>sort 
3)nested loop =>join
4)hash match
5)Top
6)select
*/
---######################################################## Task7

CREATE INDEX IX_Users_Email        ON [identity].Users (Email)        INCLUDE (FirstName, LastName);
CREATE INDEX IX_Users_LastName     ON [identity].Users (LastName)     INCLUDE (FirstName, Email);
CREATE INDEX IX_Users_CreatedAtUtc ON [identity].Users (CreatedAtUtc) INCLUDE (Email);
CREATE INDEX IX_Payments_PaidAtUtc ON finance.Payments (PaidAtUtc) INCLUDE (InvoiceId, Amount);
CREATE INDEX IX_Invoices_Number    ON finance.Invoices (InvoiceNumber);

--7.1 
--BEFORE  THE Problem => YEAR و MONTH => لازم تعمل العمليه دي علي كل الصفوف الاول وبعدا كدا تبدأ تختبر الشرط
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT Id, Email
FROM [identity].Users
WHERE YEAR(CreatedAtUtc) = 2026
AND MONTH(CreatedAtUtc) = 3;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;--   CPU time = 0 ms, elapsed time = 66 ms

--AFTER
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT Id, Email
FROM [identity].Users
WHERE CreatedAtUtc >= '2026-03-01'
  AND CreatedAtUtc <  '2026-04-01';
GO
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;--  CPU time = 0 ms, elapsed time = 0 ms

--7.2
--نفس مشكله اللي قبلها انه لازم انفذه للداتا كلها 
--BEFORE
SET STATISTICS IO ON;
SET STATISTICS TIME ON;  --   CPU time = 15 ms,  elapsed time = 62 ms

SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE DATEDIFF(DAY, PaidAtUtc,
               SYSUTCDATETIME()) <= 30;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

--AFTER WAY1
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE PaidAtUtc >= DATEADD(DAY, -30, CAST(CAST(SYSUTCDATETIME() AS DATE) AS DATETIME2)); --   CPU time = 15 ms,  elapsed time = 62 ms

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


--AFTER WAY2
SET STATISTICS IO ON;
SET STATISTICS TIME ON;--CPU time = 0 ms, elapsed time = 1 ms

DECLARE @StartDate DateTime;
SET @StartDate =DateADD(DAY,-30,GETDATE());

SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE PaidAtUtc>@StartDate


SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

---7.3 last names starting with "Abd"
--BEFORE
SET STATISTICS IO ON; --  CPU time = 16 ms,  elapsed time = 45 ms.
SET STATISTICS TIME ON;
SELECT Id, FirstName, LastName
FROM [identity].Users
WHERE LEFT(LastName, 3) = N'Abd';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
--AFTER
SET STATISTICS IO ON; -- CPU time = 16 ms,  elapsed time = 14 ms
SET STATISTICS TIME ON;
SELECT Id, FirstName, LastName
FROM [identity].Users
WHERE LastName LIKE 'Abd%'
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

--7.4
SELECT *
FROM operations.AuditLogs
WHERE Id + 1 = 50001; --NO neeeeed! =>solve the equation=>Id=50000

SELECT *
FROM operations.AuditLogs
WHERE Id  = 50000;

--7.5
SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber -->varchar => so no need for n before the ''
      = 'LAB-INV-2026-000001'; --no data and here we go again

--7.6
DECLARE @Email NVARCHAR(320) = N'...';
SELECT Id, FirstName, LastName
FROM [identity].Users                  -->don't panic => no data 
WHERE UPPER(Email) = UPPER(@Email);  --> no need for that cause by default there is no case sensitivity


-- 7.7
--BEFORE
--search screen: NULL when the box is empty
DECLARE @LastName NVARCHAR(100) = N'Hassan';
SELECT Id, FirstName, Email
FROM [identity].Users
WHERE (@LastName IS NULL
OR LastName = @LastName);

--AFTER
--DECLARE @LastName NVARCHAR(100) = N'Hassan';
SELECT Id, FirstName, Email
FROM [identity].Users
WHERE (@LastName IS NULL 
OR LastName = @LastName)
OPTION (RECOMPILE);--بيعمل execution plan جديده
GO

--7.8
--BEFORE
SET STATISTICS IO ON; --CPU time = 15 ms,  elapsed time = 69 ms
SET STATISTICS TIME ON;
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE CONVERT(CHAR(10), PaidAtUtc, 120) = '2026-08-10';--هتنفذ العمليه قبل ما تختبر الشرط
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

--After
SET STATISTICS IO ON;--CPU time = 0 ms,  elapsed time = 42 ms
SET STATISTICS TIME ON;
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE PaidAtUtc>='2026-08-10'AND PaidAtUtc<'2026-8-11'
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

--#########################################################Task 8 

-- 8.1 الكود من شات 
DROP TABLE IF EXISTS dbo.Lab_BigSort;
GO

CREATE TABLE dbo.Lab_BigSort (
    Id           INT IDENTITY(1,1) PRIMARY KEY,
    BatchNo      INT       NOT NULL,
    CustomerCode INT       NOT NULL,
    SortKey      INT       NOT NULL,
    Filler       CHAR(200) NOT NULL
);
GO

WITH n AS (
    SELECT 1 AS i
    UNION ALL
    SELECT i + 1 FROM n WHERE i < 1000
)
INSERT INTO dbo.Lab_BigSort (BatchNo, CustomerCode, SortKey, Filler)
SELECT 1, ABS(CHECKSUM(NEWID())) % 500, ABS(CHECKSUM(NEWID())), REPLICATE('x', 200)
FROM n
OPTION (MAXRECURSION 1000);
GO

CREATE STATISTICS ST_Lab_BigSort_BatchNo
ON dbo.Lab_BigSort (BatchNo) WITH FULLSCAN, NORECOMPUTE;
GO

DECLARE @i INT = 0;
WHILE @i < 8                                   -- 8 بدل 10
BEGIN
    INSERT INTO dbo.Lab_BigSort (BatchNo, CustomerCode, SortKey, Filler)
    SELECT 2 + ABS(CHECKSUM(NEWID())) % 50,
           ABS(CHECKSUM(NEWID())) % 500,
           ABS(CHECKSUM(NEWID())),
           Filler
    FROM dbo.Lab_BigSort;
    SET @i += 1;
END;
GO

SELECT COUNT(*) AS TotalRows FROM dbo.Lab_BigSort;   -- 256000
GO

DBCC SHOW_STATISTICS ('dbo.Lab_BigSort', 'ST_Lab_BigSort_BatchNo') WITH STAT_HEADER, HISTOGRAM;


SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT Id, BatchNo, CustomerCode, SortKey, Filler
FROM dbo.Lab_BigSort
WHERE BatchNo > 1
ORDER BY SortKey
OPTION (USE HINT ('FORCE_LEGACY_CARDINALITY_ESTIMATION'));


UPDATE STATISTICS dbo.Lab_BigSort ST_Lab_BigSort_BatchNo WITH FULLSCAN;
GO

DBCC SHOW_STATISTICS ('dbo.Lab_BigSort', 'ST_Lab_BigSort_BatchNo') WITH STAT_HEADER, HISTOGRAM;

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT Id, BatchNo, CustomerCode, SortKey, Filler
FROM dbo.Lab_BigSort
WHERE BatchNo > 1
ORDER BY SortKey
OPTION (USE HINT ('FORCE_LEGACY_CARDINALITY_ESTIMATION'));


--####################################################################Task9

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT DISTINCT CustomerCode
FROM dbo.Lab_BigSort;

SELECT DISTINCT Id
FROM dbo.Lab_BigSort;
--###################################################################Task11
--11.1
--المدير الأكاديمي رفع درجة النجاح لكل كورسات قسم DSAI ل 65
--JUST FOR TEST
DECLARE @DEP_ID_DSAI INT;
SET @DEP_ID_DSAI =(SELECT Id
                    FROM academic.Departments
                    where code='DSAI')
--Query
UPDATE academic.Courses
SET PassingScore=65
WHERE DepartmentId=@DEP_ID_DSAI
--Test
SELECT Code ,DepartmentId,  PassingScore
FROM academic.Courses
WHERE DepartmentId =@DEP_ID_DSAI


--11.2
SELECT TOP(10) ID ,
               StudentId,
               SectionId,
               FinalScore,
               
               CASE 
                WHEN FinalScore>=90 THEN 'A'
                WHEN FinalScore>=80 THEN 'B'
                WHEN FinalScore>=70 THEN 'C'
                WHEN FinalScore>=60 THEN 'D'
                ELSE 'F'
                END AS GRADE
FROM delivery.Enrollments
WHERE FinalScore IS NOT NULL

--11.3
SELECT *
FROM [Identity].Roles

DELETE FROM [identity].Roles
WHERE Code LIKE N'TEACHING%'
  AND IsSystem = 0;

--TEST
SELECT *
FROM [Identity].Roles


--11.4
CREATE TABLE dbo.Lab_PaymentStaging (
    Id                INT IDENTITY(1,1) PRIMARY KEY,
    InvoiceId         BIGINT        NOT NULL,
    PaymentMethodId   TINYINT       NOT NULL,
    Amount            DECIMAL(12,2) NOT NULL,
    CurrencyCode      CHAR(3)       NOT NULL,
    ExternalReference NVARCHAR(200) NULL,
    PaidAtUtc         DATETIME2     NULL
);
GO

INSERT INTO dbo.Lab_PaymentStaging (InvoiceId, PaymentMethodId, Amount, CurrencyCode, ExternalReference, PaidAtUtc)
VALUES (1, 1, 1500.00, N'EGP', N'FILE-001', SYSUTCDATETIME()),
       (2, 1,  750.50, N'EGP', N'FILE-002', SYSUTCDATETIME()),
       (3, 2, 2000.00, N'EGP', N'FILE-003', SYSUTCDATETIME());
GO

SELECT COUNT(*) AS RowsBefore FROM dbo.Lab_PaymentStaging;   --3

TRUNCATE TABLE dbo.Lab_PaymentStaging;

SELECT COUNT(*) AS RowsAfter FROM dbo.Lab_PaymentStaging;    --0
GO


-- 11.5
SELECT OBJECT_SCHEMA_NAME(object_id) AS SchemaName, name AS TableName
FROM sys.tables
WHERE name LIKE N'Lab[_]%';
GO

DROP TABLE IF EXISTS dbo.Lab_PaymentStaging;
DROP TABLE IF EXISTS dbo.Lab_BigSort;

GO

--12 معرفتهاش لووحدي => محتاجه تتذاكر تاني

-- 12.1: تعديل + تسجيل التاريخ في statement واحد

-- 12.1
CREATE TABLE dbo.Lab_CoursePassMarkHistory (
    Id              INT IDENTITY(1,1) PRIMARY KEY,
    CourseId        INT           NOT NULL,
    OldPassingScore DECIMAL(5,2)  NOT NULL,
    NewPassingScore DECIMAL(5,2)  NOT NULL,
    ChangedAtUtc    DATETIME2     NOT NULL,
    ChangedBy       NVARCHAR(128) NOT NULL
);
GO

UPDATE academic.Courses
SET PassingScore = 70
OUTPUT inserted.Id,
       deleted.PassingScore,      -- القيمة القديمة
       inserted.PassingScore,     -- القيمة الجديدة
       SYSUTCDATETIME(),          -- امتى
       SUSER_SNAME()              -- مين
INTO dbo.Lab_CoursePassMarkHistory (CourseId, OldPassingScore, NewPassingScore, ChangedAtUtc, ChangedBy)
WHERE DepartmentId = (SELECT Id FROM academic.Departments WHERE Code = N'<كود القسم>')
  AND PassingScore <> 70;         -- ما نسجّلش صفوف ماتغيّرتش
GO

SELECT * FROM dbo.Lab_CoursePassMarkHistory;
GO


-- 12.2
CREATE TABLE dbo.Lab_AnnouncementsArchive (
    Id              BIGINT        NOT NULL PRIMARY KEY,   -- من غير IDENTITY، بنحفظ الـ Id الأصلي
    SectionId       BIGINT        NULL,
    Title           NVARCHAR(200) NOT NULL,
    Body            NVARCHAR(MAX) NOT NULL,
    PublishedAtUtc  DATETIME2     NULL,
    ExpiresAtUtc    DATETIME2     NULL,
    CreatedByUserId BIGINT        NOT NULL,
    CreatedAtUtc    DATETIME2     NOT NULL,
    UpdatedAtUtc    DATETIME2     NOT NULL,
    Status          TINYINT       NOT NULL,
    ArchivedAtUtc   DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

-- فحص قبل: كام إعلان هيتأثر
SELECT COUNT(*) AS WillBeArchived
FROM communication.Announcements
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());
GO

-- 12.2: مسح + أرشفة في statement واحد
DELETE FROM communication.Announcements
OUTPUT deleted.Id, deleted.SectionId, deleted.Title, deleted.Body,
       deleted.PublishedAtUtc, deleted.ExpiresAtUtc, deleted.CreatedByUserId,
       deleted.CreatedAtUtc, deleted.UpdatedAtUtc, deleted.Status
INTO dbo.Lab_AnnouncementsArchive
     (Id, SectionId, Title, Body, PublishedAtUtc, ExpiresAtUtc,
      CreatedByUserId, CreatedAtUtc, UpdatedAtUtc, Status)
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());
GO

SELECT COUNT(*) AS Archived FROM dbo.Lab_AnnouncementsArchive;   -- لازم = WillBeArchived
SELECT COUNT(*) AS StillExpired
FROM communication.Announcements
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());       -- لازم 0
GO

DROP TABLE IF EXISTS dbo.Lab_CoursePassMarkHistory;
DROP TABLE IF EXISTS dbo.Lab_AnnouncementsArchive;

-- 13.1
CREATE TABLE dbo.Lab_WebsiteCourseCatalog (
    CourseId      INT           NOT NULL PRIMARY KEY,   -- نفس Id الكورس الحقيقي
    Code          VARCHAR(30)   NOT NULL,
    Title         NVARCHAR(200) NOT NULL,
    CreditHours   DECIMAL(5,2)  NOT NULL,
    IsVisible     BIT           NOT NULL,
    LastSyncedUtc DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
-- 13.2
MERGE dbo.Lab_WebsiteCourseCatalog WITH (HOLDLOCK) AS t      -- الهدف: جدول الموقع
USING academic.Courses AS s                                   -- المصدر: الكورسات الحقيقية
   ON t.CourseId = s.Id

-- 1) كورس جديد ومفعّل: يظهر على الموقع
WHEN NOT MATCHED BY TARGET AND s.IsActive = 1 THEN
    INSERT (CourseId, Code, Title, CreditHours, IsVisible, LastSyncedUtc)
    VALUES (s.Id, s.Code, s.Title, s.CreditHours, 1, SYSUTCDATETIME())

-- 2) موجود: عدّل اللي اتغيّر، واخفي/أظهر حسب IsActive
WHEN MATCHED AND (   t.Code        <> s.Code
                  OR t.Title       <> s.Title
                  OR t.CreditHours <> s.CreditHours
                  OR t.IsVisible   <> s.IsActive) THEN
    UPDATE SET t.Code          = s.Code,
               t.Title         = s.Title,
               t.CreditHours   = s.CreditHours,
               t.IsVisible     = s.IsActive,
               t.LastSyncedUtc = SYSUTCDATETIME()

-- 3) اتمسح من الجدول الحقيقي: نخبّيه بس، مانمسحوش من الموقع
WHEN NOT MATCHED BY SOURCE AND t.IsVisible = 1 THEN
    UPDATE SET t.IsVisible     = 0,
               t.LastSyncedUtc = SYSUTCDATETIME()

OUTPUT $action               AS Action,
       COALESCE(inserted.CourseId, deleted.CourseId) AS CourseId,
       deleted.Code          AS OldCode,
       inserted.Code         AS NewCode,
       deleted.Title         AS OldTitle,
       inserted.Title        AS NewTitle,
       deleted.IsVisible     AS WasVisible,
       inserted.IsVisible    AS NowVisible;



       SELECT COUNT(*) AS OnWebsite,
       SUM(CASE WHEN IsVisible = 1 THEN 1 ELSE 0 END) AS Visible,
       MAX(LastSyncedUtc) AS LastSync
FROM dbo.Lab_WebsiteCourseCatalog;

SELECT COUNT(*) AS RealCourses,
       SUM(CASE WHEN IsActive = 1 THEN 1 ELSE 0 END) AS ActiveCourses
FROM academic.Courses;
