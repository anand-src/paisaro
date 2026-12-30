-- Synthetic fixture exported by the v11 Ledger implementation.

CREATE TABLE accounts(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, kind TEXT NOT NULL, archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)), included INTEGER NOT NULL DEFAULT 1 CHECK(included IN (0,1)), preferred INTEGER NOT NULL DEFAULT 0 CHECK(preferred IN (0,1)), bank_id INTEGER REFERENCES accounts(id), icon INTEGER NOT NULL DEFAULT 0 CHECK(icon BETWEEN 0 AND 4), color INTEGER NOT NULL DEFAULT 0 CHECK(color BETWEEN 0 AND 4), holder TEXT NOT NULL DEFAULT '', last_four TEXT NOT NULL DEFAULT '' CHECK(last_four='' OR last_four GLOB '[0-9][0-9][0-9][0-9]'), currency TEXT NOT NULL DEFAULT 'INR' CHECK(currency='INR'), accent INTEGER NOT NULL DEFAULT 0 CHECK(accent BETWEEN 0 AND 4));

CREATE TABLE categories(id INTEGER PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL, archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)), icon INTEGER NOT NULL DEFAULT 0 CHECK(icon BETWEEN 0 AND 4), color INTEGER NOT NULL DEFAULT 0 CHECK(color BETWEEN 0 AND 4));

CREATE TABLE events(id INTEGER PRIMARY KEY, kind TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), source INTEGER NOT NULL REFERENCES accounts, destination INTEGER REFERENCES accounts, category INTEGER REFERENCES categories, note TEXT NOT NULL, stamp INTEGER NOT NULL);

CREATE TABLE entries(event INTEGER NOT NULL REFERENCES events ON DELETE CASCADE, account INTEGER NOT NULL REFERENCES accounts, delta INTEGER NOT NULL, PRIMARY KEY(event,account));

CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT NOT NULL);

CREATE TABLE labels(id INTEGER PRIMARY KEY,name TEXT NOT NULL COLLATE NOCASE UNIQUE,color INTEGER NOT NULL CHECK(color BETWEEN 0 AND 4));

CREATE TABLE event_labels(event INTEGER NOT NULL REFERENCES events ON DELETE CASCADE,label INTEGER NOT NULL REFERENCES labels ON DELETE CASCADE,PRIMARY KEY(event,label));

CREATE TABLE cards(account INTEGER PRIMARY KEY REFERENCES accounts ON DELETE CASCADE,credit_limit INTEGER NOT NULL CHECK(credit_limit>0),cycle INTEGER NOT NULL CHECK(cycle BETWEEN 1 AND 31),due INTEGER NOT NULL CHECK(due BETWEEN 1 AND 31));

CREATE TABLE budgets(category INTEGER NOT NULL REFERENCES categories(id),month INTEGER NOT NULL,amount INTEGER NOT NULL CHECK(amount>0),recurring INTEGER NOT NULL CHECK(recurring IN(0,1)),PRIMARY KEY(category,month));

CREATE TABLE ious(id INTEGER PRIMARY KEY REFERENCES events(id),person TEXT NOT NULL,due INTEGER);

CREATE TABLE iou_payments(event INTEGER PRIMARY KEY REFERENCES events(id),iou INTEGER NOT NULL REFERENCES ious(id));

CREATE TABLE loans(id INTEGER PRIMARY KEY,name TEXT NOT NULL,lender TEXT NOT NULL,account INTEGER NOT NULL REFERENCES accounts,principal INTEGER NOT NULL CHECK(principal>0),rate INTEGER NOT NULL,months INTEGER NOT NULL,start INTEGER NOT NULL,due_day INTEGER NOT NULL,notes TEXT NOT NULL,disbursement INTEGER UNIQUE REFERENCES events);

CREATE TABLE installments(loan INTEGER NOT NULL REFERENCES loans,number INTEGER NOT NULL,due INTEGER NOT NULL,principal INTEGER NOT NULL CHECK(principal>=0),interest INTEGER NOT NULL CHECK(interest>=0),paid INTEGER,principal_event INTEGER UNIQUE REFERENCES events,interest_event INTEGER UNIQUE REFERENCES events,PRIMARY KEY(loan,number));

CREATE TABLE alerts(id INTEGER PRIMARY KEY AUTOINCREMENT,event_key TEXT NOT NULL UNIQUE,kind TEXT NOT NULL,due INTEGER NOT NULL,seen INTEGER NOT NULL DEFAULT 0,active INTEGER NOT NULL DEFAULT 1,armed INTEGER NOT NULL DEFAULT 0);

CREATE INDEX event_date ON events(stamp);

CREATE INDEX entry_account ON entries(account);

CREATE INDEX event_category ON events(category);

CREATE INDEX event_kind ON events(kind);

CREATE UNIQUE INDEX single_default ON accounts(preferred) WHERE preferred=1;

CREATE INDEX label_events ON event_labels(label,event);

CREATE TRIGGER label_limit BEFORE INSERT ON event_labels WHEN (SELECT count(*) FROM event_labels WHERE event=NEW.event)>=5 BEGIN SELECT RAISE(ABORT,'Too many labels'); END;

CREATE INDEX iou_repayments ON iou_payments(iou);

CREATE VIEW iou_balances AS SELECT i.*,e.kind,e.note,e.source,e.stamp,e.amount principal,e.amount-COALESCE((SELECT SUM(p.amount) FROM iou_payments r JOIN events p ON p.id=r.event WHERE r.iou=i.id),0) remaining FROM ious i JOIN events e ON e.id=i.id;

CREATE INDEX installment_due ON installments(paid,due);
INSERT INTO accounts (id,name,kind,archived,included,preferred,bank_id,icon,color,holder,last_four,currency,accent) VALUES (1,'Legacy Bank','Bank',0,1,1,NULL,0,1,'','','INR',0);
INSERT INTO accounts (id,name,kind,archived,included,preferred,bank_id,icon,color,holder,last_four,currency,accent) VALUES (2,'Legacy UPI','UPI',0,0,0,1,4,4,'','','INR',0);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (1,'घर का खाना','expense',0,2,3);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (2,'Transport','expense',0,0,2);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (3,'Shopping','expense',0,0,3);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (4,'Groceries','expense',0,0,4);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (5,'Rent','expense',0,0,0);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (6,'Bills & Utilities','expense',0,0,1);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (7,'Education','expense',0,0,2);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (8,'Health','expense',0,0,3);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (9,'Entertainment','expense',0,0,4);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (10,'Travel','expense',0,0,0);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (11,'Subscriptions','expense',0,0,1);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (12,'Loan Interest','expense',0,0,2);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (13,'Other Expenses','expense',0,0,3);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (14,'Salary','income',0,0,4);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (15,'Freelancing','income',0,0,0);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (16,'Business','income',0,0,1);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (17,'Allowance','income',0,0,2);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (18,'Gifts','income',0,0,3);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (19,'Interest','income',0,0,4);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (20,'Other Income','income',0,0,0);
INSERT INTO categories (id,name,kind,archived,icon,color) VALUES (21,'Legacy custom','expense',0,0,1);
INSERT INTO events (id,kind,amount,source,destination,category,note,stamp) VALUES (1,'opening',556800,1,NULL,NULL,'',1795939278208);
INSERT INTO events (id,kind,amount,source,destination,category,note,stamp) VALUES (2,'expense',250000,2,NULL,1,'',1795939278211);
INSERT INTO entries (event,account,delta) VALUES (1,1,556800);
INSERT INTO entries (event,account,delta) VALUES (2,1,-250000);
INSERT INTO settings (key,value) VALUES ('language','hi');
INSERT INTO budgets (category,month,amount,recurring) VALUES (1,24323,300000,1);
INSERT INTO labels (id,name,color) VALUES (1,'Legacy label',2);
PRAGMA user_version=11;
