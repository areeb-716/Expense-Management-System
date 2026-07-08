CREATE TABLE tblAuditLogs (
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    TableName NVARCHAR(50),
    Action NVARCHAR(20), 
    RecordID INT,
    Details NVARCHAR(MAX),
    ActionDate DATETIME DEFAULT GETDATE()
);
GO


-- Insert Trigger
CREATE TRIGGER trg_Users_Insert ON tblUsers AFTER INSERT AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Users', 'INSERT', Id, 'New user created: ' + username FROM inserted;
END;
GO

-- Delete Trigger
CREATE TRIGGER trg_Users_Delete ON tblUsers AFTER DELETE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Users', 'DELETE', Id, 'User removed: ' + username FROM deleted;
END;
GO



-- Insert Trigger
CREATE TRIGGER trg_Income_Insert ON tblIncome AFTER INSERT AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Income', 'INSERT', id, 'Added income: ' + item + ' (Amount: ' + CAST(income AS VARCHAR) + ')' FROM inserted;
END;
GO

-- Update Trigger (Tracks old vs new amount)
CREATE TRIGGER trg_Income_Update ON tblIncome AFTER UPDATE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Income', 'UPDATE', i.id, 
    'Changed ' + i.item + ' from ' + CAST(d.income AS VARCHAR) + ' to ' + CAST(i.income AS VARCHAR)
    FROM inserted i INNER JOIN deleted d ON i.id = d.id;
END;
GO



-- Delete Income
CREATE TRIGGER trg_Income_Delete ON tblIncome AFTER DELETE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Income', 'DELETE', id, 'Deleted income item: ' + item + ' (Amount: ' + CAST(income AS VARCHAR) + ')' FROM deleted;
END;
GO




-- Insert Trigger
CREATE TRIGGER trg_Expenses_Insert ON tblExpenses AFTER INSERT AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Expenses', 'INSERT', id, 'New expense: ' + item + ' (' + CAST(expense AS VARCHAR) + ')' FROM inserted;
END;
GO

-- Update Trigger
CREATE TRIGGER trg_Expenses_Update ON tblExpenses AFTER UPDATE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Expenses', 'UPDATE', i.id, 
    'Modified ' + i.item + ': Old: ' + CAST(d.expense AS VARCHAR) + ', New: ' + CAST(i.expense AS VARCHAR)
    FROM inserted i INNER JOIN deleted d ON i.id = d.id;
END;
GO

-- Delete Expense
CREATE TRIGGER trg_Expenses_Delete ON tblExpenses AFTER DELETE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Expenses', 'DELETE', id, 'Deleted expense item: ' + item + ' (Cost: ' + CAST(expense AS VARCHAR) + ')' FROM deleted;
END;
GO




CREATE TRIGGER trg_Categories_Insert ON tblCategories AFTER INSERT AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Categories', 'INSERT', id, 'New category added: ' + category FROM inserted;
END;
GO




-- Update Category
CREATE TRIGGER trg_Categories_Update ON tblCategories AFTER UPDATE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Categories', 'UPDATE', i.id, 
    'Category updated from "' + d.category + '" to "' + i.category + '"'
    FROM inserted i INNER JOIN deleted d ON i.id = d.id;
END;
GO

-- Delete Category
CREATE TRIGGER trg_Categories_Delete ON tblCategories AFTER DELETE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Categories', 'DELETE', id, 'Removed category: ' + category FROM deleted;
END;
GO







SELECT * FROM tblAuditLogs ORDER BY ActionDate ;



DROP TRIGGER IF EXISTS trg_Income_Update;
DROP TRIGGER IF EXISTS trg_Expenses_Update;
GO




ALTER TRIGGER trg_Income_Update ON tblIncome AFTER UPDATE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Income', 'UPDATE', i.id, 
    CASE 
        WHEN i.category <> d.category THEN 'Category changed from "' + d.category + '" to "' + i.category + '"'
        WHEN i.item <> d.item THEN 'Item name changed from "' + d.item + '" to "' + i.item + '"'
        WHEN i.income <> d.income THEN 'Amount for ' + i.item + ' changed from ' + CAST(d.income AS VARCHAR) + ' to ' + CAST(i.income AS VARCHAR)
        ELSE 'Updated other details for ' + i.item
    END
    FROM inserted i INNER JOIN deleted d ON i.id = d.id;
END;
GO

ALTER TRIGGER trg_Expenses_Update ON tblExpenses AFTER UPDATE AS
BEGIN
    INSERT INTO tblAuditLogs (TableName, Action, RecordID, Details)
    SELECT 'Expenses', 'UPDATE', i.id, 
    CASE 
        WHEN i.category <> d.category THEN 'Category changed from "' + d.category + '" to "' + i.category + '"'
        WHEN i.item <> d.item THEN 'Item name changed from "' + d.item + '" to "' + i.item + '"'
        WHEN i.expense <> d.expense THEN 'Cost of ' + i.item + ' changed from ' + CAST(d.expense AS VARCHAR) + ' to ' + CAST(i.expense AS VARCHAR)
        ELSE 'Updated other details for ' + i.item
    END
    FROM inserted i INNER JOIN deleted d ON i.id = d.id;
END;
GO



CREATE TRIGGER trg_UpdateCategoryReferences
ON tblCategories
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Check if the Category Name actually changed
    IF UPDATE(category)
    BEGIN
        -- Update tblIncome
        UPDATE i
        SET i.category = ins.category
        FROM tblIncome i
        INNER JOIN deleted d ON i.category = d.category
        INNER JOIN inserted ins ON d.id = ins.id;

        -- Update tblExpenses
        UPDATE e
        SET e.category = ins.category
        FROM tblExpenses e
        INNER JOIN deleted d ON e.category = d.category
        INNER JOIN inserted ins ON d.id = ins.id;
    END
END;

