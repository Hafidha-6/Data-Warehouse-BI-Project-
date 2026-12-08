IF DB_ID('Prosper_DW') IS NULL 
    CREATE DATABASE Prosper_DW;
GO

USE Prosper_DW;
GO

IF OBJECT_ID(N'dbo.Stg_ProsperLoans' , N'U') IS NOT NULL 
    DROP TABLE dbo.Stg_ProsperLoans;
GO

CREATE TABLE dbo.Stg_ProsperLoans (

    SourceRowID BIGINT IDENTITY(1,1) NOT NULL
    CONSTRAINT PK_STG_ProsperLoans PRIMARY KEY,

    ListingKey VARCHAR(100) NULL,
    MemberKey VARCHAR(100) NULL,
    LoanOriginationDate VARCHAR(100) NULL,
    ClosedDate VARCHAR(100) NULL, 
    Term VARCHAR(100) NULL,
    LoanStatus VARCHAR(100) NULL,
    BorrowerAPR VARCHAR(100) NULL,
    BorrowerRate VARCHAR(100) NULL,
    ProsperRating_Alpha VARCHAR(100) NULL,
    CreditGrade VARCHAR(100) NULL,
    ProsperScore VARCHAR(100) NULL,
    ListingCategory_numeric VARCHAR(100) NULL,
    BorrowerState VARCHAR(100) NULL,
    Occupation VARCHAR(100) NULL,
    EmploymentStatus VARCHAR(100) NULL,
    IsBorrowerHomeowner VARCHAR(100) NULL,
    IncomeRange VARCHAR(100) NULL,
    StatedMonthlyIncome VARCHAR(100) NULL,
    LoanOriginalAmount VARCHAR(100) NULL,
    LP_InterestandFees VARCHAR(100) NULL,
    LP_ServiceFees VARCHAR(100) NULL,
    LP_CollectionFees VARCHAR(100) NULL,
    LP_GrossPrincipalLoss VARCHAR(100) NULL,
    LP_NetPrincipalLoss VARCHAR(100) NULL,
    LP_CustomerPayments VARCHAR(100) NULL,
    LP_CustomerPrincipalPayments VARCHAR(100) NULL
);
GO

IF OBJECT_ID(N'dbo.Fact_Loans', N'U') IS NOT NULL 
    DROP TABLE dbo.Fact_Loans;
IF OBJECT_ID(N'dbo.Dim_Date', N'U') IS NOT NULL 
    DROP TABLE dbo.Dim_Date;
IF OBJECT_ID(N'dbo.Dim_LoanType', N'U') IS NOT NULL 
    DROP TABLE dbo.Dim_LoanType;
IF OBJECT_ID(N'dbo.Dim_Borrower', N'U') IS NOT NULL 
    DROP TABLE dbo.Dim_Borrower;
IF OBJECT_ID(N'dbo.Dim_Location', N'U') IS NOT NULL 
    DROP TABLE dbo.Dim_Location;
GO

CREATE TABLE dbo.Dim_Date (
        DateKey INT IDENTITY(1,1) NOT NULL 
        CONSTRAINT PK_Dim_Date PRIMARY KEY,
        FullDate DATE NOT NULL
        CONSTRAINT UQ_Dim_Date_FullDate UNIQUE,
        CalendarYear SMALLINT NOT NULL,
        QuarterNumber TINYINT NOT NULL,
        QuarterLabel VARCHAR(2) NOT NULL,
        MonthNumber TINYINT NOT NULL,
        MonthName VARCHAR(20) NOT NULL,
        DayNumber TINYINT NOT NULL,
        DayOfWeekNumber TINYINT NOT NULL,
        DayOfWeekName VARCHAR(20) NOT NULL
);
GO

SET IDENTITY_INSERT dbo.Dim_Date ON;

INSERT INTO dbo.Dim_Date (
        DateKey, FullDate, CalendarYear, QuarterNumber, QuarterLabel, MonthNumber, MonthName,DayNumber, DayOfWeekNumber, DayOfWeekName)
Values(
0, '19000101', 1900, 1, 'Q1', 1, 'Unknown', 1,1, 'Unknown' 
); 
SET IDENTITY_INSERT dbo.Dim_Date OFF;
GO

;WITH DateSeries AS 
(
        SELECT CAST('20000101' AS DATE) AS FullDate
        UNION ALL
        SELECT DATEADD (DAY, 1, FullDate)
        FROM DateSeries
        WHERE FullDate < CAST('20351231' AS DATE)
)
INSERT INTO dbo.Dim_Date
( 
        FullDate, CalendarYear, QuarterNumber, QuarterLabel, MonthNumber, MonthName, DayNumber, DayOfWeekNumber,DayOfWeekName)
SELECT
       FullDate,
       YEAR(FullDate),
       DATEPART(QUARTER, FullDate),
       CONCAT('Q', DATEPART(QUARTER, FullDate)),
       MONTH(FullDate),
       DATENAME(MONTH, FullDate),
       DAY(FullDate),
       ((DATEDIFF(DAY, '19000101', FullDate) % 7) + 1),
       DATENAME(WEEKDAY, FullDate)
FROM DateSeries
OPTION (MAXRECURSION 0); 
GO

CREATE TABLE dbo.Dim_Borrower (
       BorrowerKey INT IDENTITY(1,1) NOT NULL 
       CONSTRAINT PK_Dim_Borrower PRIMARY KEY,
       MemberKey VARCHAR(100) NOT NULL
       CONSTRAINT UQ_Dim_Borrower_MemberKey UNIQUE,
       EmploymentLabel VARCHAR(100) NULL,
       IncomeBracket VARCHAR(100) NULL,
       OccupationLabel VARCHAR(200) NULL,
       HomeownerStatus VARCHAR(20) NULL,
       StatedMonthlyIncome DECIMAL(18,2) NULL
);
GO

SET IDENTITY_INSERT dbo.Dim_Borrower ON;
INSERT INTO dbo.Dim_Borrower (
      BorrowerKey, MemberKey, EmploymentLabel, IncomeBracket, OccupationLabel, HomeownerStatus)
VALUES (
0, 'UNKNOWN', 'Unknown', 'Unknown', 'Unknown','Unknown'
);

SET IDENTITY_INSERT dbo.Dim_Borrower OFF;
GO


CREATE TABLE dbo.Dim_Location(
       LocationKey INT IDENTITY(1,1) NOT NULL
       CONSTRAINT PK_Dim_Location PRIMARY KEY,
       StateLabel VARCHAR(20) NOT NULL
       CONSTRAINT UQ_Dim_Location UNIQUE,
       RegionLabel VARCHAR(30) NULL
);
GO
SET IDENTITY_INSERT dbo.Dim_Location ON;
INSERT INTO dbo.Dim_Location(
      LocationKey, StateLabel, RegionLabel)
Values( 
      0, 'UNKNOWN' , 'Unknown' 
);
SET IDENTITY_INSERT dbo.Dim_Location OFF;
GO


CREATE TABLE dbo.Dim_LoanType (
      LoanTypeKey INT IDENTITY(1,1) NOT NULL
      CONSTRAINT PK_Dim_LoanType PRIMARY KEY,
      TermMonths INT NOT NULL,
      LoanPurposeCode INT NOT NULL,
      LoanPurposeLabel VARCHAR(100) NULL,
      CONSTRAINT UQ_Dim_LoanType UNIQUE (TermMonths, LoanPurposeCode)
);
GO

SET IDENTITY_INSERT dbo.Dim_LoanType ON;
INSERT INTO dbo.Dim_LoanType (
     LoanTypeKey, TermMonths, LoanPurposeCode, LoanPurposeLabel )
VALUES(
     0, -1, -1, 'Unknown' 
);
SET IDENTITY_INSERT dbo.Dim_LoanType OFF;
GO

CREATE TABLE dbo.Fact_Loans (
    FactLoanKey BIGINT IDENTITY(1,1) NOT NULL,
    ListingKey VARCHAR(100) NOT NULL,
    OriginationDateKey INT NOT NULL,
    ClosedDateKey INT NOT NULL,
    BorrowerKey INT NOT NULL,
    LocationKey INT NOT NULL,
    LoanTypeKey INT NOT NULL,
    LoanStatus VARCHAR(100) NULL,
    ProsperRating_Alpha VARCHAR(20) NULL,
    CreditGrade VARCHAR(20) NULL,
    ProsperScore DECIMAL(8,2) NULL,
    LoanOriginalAmount DECIMAL(18,2) NULL,
    BorrowerAPR DECIMAL(12,6) NULL,
    BorrowerRate DECIMAL(12,6) NULL,
    InterestAndFees DECIMAL(18,2) NULL,
    ServiceFees DECIMAL(18,2) NULL,
    CollectionFees DECIMAL(18,2) NULL,
    GrossPrincipalLoss DECIMAL(18,2) NULL,
    NetPrincipalLoss DECIMAL(18,2) NULL,
    CustomerPayments DECIMAL(18,2) NULL,
    CustomerPrincipalPayments DECIMAL(18,2) NULL,
    CONSTRAINT PK_Fact_Loans PRIMARY KEY (FactLoanKey),
    CONSTRAINT UQ_Fact_Loans_ListingKey UNIQUE (ListingKey),
    CONSTRAINT FK_Fact_Loans_OriginationDate FOREIGN KEY (OriginationDateKey) REFERENCES dbo.Dim_Date (DateKey), 
    CONSTRAINT FK_Fact_Loans_ClosedDate FOREIGN KEY (ClosedDateKey) REFERENCES dbo.Dim_Date(DateKey),
    CONSTRAINT FK_Fact_Loans_Borrower FOREIGN KEY (BorrowerKey) REFERENCES dbo.Dim_Borrower (BorrowerKey),
    CONSTRAINT FK_Fact_Loans_Location FOREIGN KEY (LocationKey) REFERENCES dbo.Dim_Location (LocationKey),
    CONSTRAINT FK_Fact_Loans_LoanType FOREIGN KEY (LoanTypeKey) REFERENCES dbo.Dim_LoanType (LoanTypeKey)
);
GO



SELECT 
   TABLE_SCHEMA,
   TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES 
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME ;
GO

SELECT 
   COUNT(*) AS TotalDateRecords,
   MIN(FullDate) AS FirstDate,
   Max(FullDate) AS LastDate
FROM dbo.Dim_Date;
GO

SELECT * FROM dbo.Dim_Date WHERE DateKey = 0;
SELECT * FROM dbo.Dim_Borrower WHERE BorrowerKey = 0;
SELECT * FROM dbo.Dim_Location WHERE LocationKey = 0;
SELECT * FROM dbo.Dim_LoanType WHERE LoanTypeKey = 0;
GO 





