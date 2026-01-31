-- AUTHORS
CREATE TABLE Authors
(
    AuthorID INT PRIMARY KEY,
    AuthorName VARCHAR(100)
);

-- BOOKS
CREATE TABLE Books
(
    BookID INT PRIMARY KEY,
    Title VARCHAR(150),
    AuthorID INT,
    FOREIGN KEY (AuthorID) REFERENCES Authors(AuthorID)
);

-- BOOK COPIES
CREATE TABLE BookCopies
(
    CopyID INT PRIMARY KEY,
    BookID INT,
    IsAvailable BIT,  -- 1 = Available, 0 = Borrowed
    FOREIGN KEY (BookID) REFERENCES Books(BookID)
);

-- USERS
CREATE TABLE Users
(
    UserID INT PRIMARY KEY,
    UserName VARCHAR(100)
);

-- BORROWING
CREATE TABLE Borrowing
(
    BorrowID INT IDENTITY PRIMARY KEY,
    UserID INT,
    CopyID INT,
    BorrowDate DATE,
    ReturnDate DATE NULL,
    FOREIGN KEY (UserID) REFERENCES Users(UserID),
    FOREIGN KEY (CopyID) REFERENCES BookCopies(CopyID)
);
GO
CREATE PROCEDURE sp_CheckoutBook
    @UserID INT,
    @CopyID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM BookCopies
        WHERE CopyID = @CopyID AND IsAvailable = 1
    )
    BEGIN
        INSERT INTO Borrowing(UserID, CopyID, BorrowDate, ReturnDate)
        VALUES (@UserID, @CopyID, GETDATE(), NULL);

        UPDATE BookCopies
        SET IsAvailable = 0
        WHERE CopyID = @CopyID;

        PRINT 'Book checked out successfully';
    END
    ELSE
    BEGIN
        PRINT 'Book copy is not available';
    END
END;
GO
CREATE PROCEDURE sp_ReturnBook
    @UserID INT,
    @CopyID INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE Borrowing
    SET ReturnDate = GETDATE()
    WHERE UserID = @UserID
      AND CopyID = @CopyID
      AND ReturnDate IS NULL;

    UPDATE BookCopies
    SET IsAvailable = 1
    WHERE CopyID = @CopyID;

    PRINT 'Book returned successfully';
END;
GO
CREATE FUNCTION fn_BookCountByAuthor (@AuthorID INT)
RETURNS INT
AS
BEGIN
    DECLARE @Count INT;

    SELECT @Count = COUNT(*)
    FROM Books
    WHERE AuthorID = @AuthorID;

    RETURN @Count;
END;
GO
CREATE FUNCTION fn_OverdueBorrowings()
RETURNS TABLE
AS
RETURN
(
    SELECT
        B.BorrowID,
        B.UserID,
        B.CopyID,
        B.BorrowDate
    FROM Borrowing B
    WHERE B.ReturnDate IS NULL
      AND DATEDIFF(DAY, B.BorrowDate, GETDATE()) > 7
);
GO
EXEC sp_CheckoutBook @UserID = 1, @CopyID = 101;

EXEC sp_ReturnBook @UserID = 1, @CopyID = 101;

SELECT dbo.fn_BookCountByAuthor(2);

SELECT * FROM dbo.fn_OverdueBorrowings();
