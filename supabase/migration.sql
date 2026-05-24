-- ============================================
-- GeoBankMuscat - Supabase Migration Script
-- ============================================

-- Enable UUID extension if needed
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================
-- 1. PERMISSIONS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS permissions (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    is_system BOOLEAN NOT NULL DEFAULT FALSE
);

-- ============================================
-- 2. ROLES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS roles (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

-- ============================================
-- 3. ROLE_PERMISSIONS TABLE (junction)
-- ============================================
CREATE TABLE IF NOT EXISTS role_permissions (
    role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id INTEGER NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (role_id, permission_id)
);

-- ============================================
-- 4. USERS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    full_name_en VARCHAR(100),
    full_name_ar VARCHAR(100),
    email VARCHAR(255) UNIQUE,
    password TEXT,
    is_first_login BOOLEAN NOT NULL DEFAULT TRUE,
    is_verified BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ
);

-- ============================================
-- 5. USER_ROLES TABLE (junction)
-- ============================================
CREATE TABLE IF NOT EXISTS user_roles (
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, role_id)
);

-- ============================================
-- 6. SERVICES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS services (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    name_ar VARCHAR(100) NOT NULL,
    description VARCHAR(500),
    icon_class VARCHAR(50),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================
-- 7. BRANCHES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS branches (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    name_ar VARCHAR(100) NOT NULL,
    type INTEGER NOT NULL, -- 1=Retail, 2=Corporate, 3=ServiceCenter, 4=ATM
    latitude NUMERIC(10, 7) NOT NULL,
    longitude NUMERIC(10, 7) NOT NULL,
    address VARCHAR(500) NOT NULL,
    address_ar VARCHAR(500),
    phone VARCHAR(20),
    working_hours_weekdays VARCHAR(100),
    working_hours_weekend VARCHAR(100),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    image_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ
);

-- ============================================
-- 8. BRANCH_SERVICES TABLE (junction)
-- ============================================
CREATE TABLE IF NOT EXISTS branch_services (
    id SERIAL PRIMARY KEY,
    branch_id INTEGER NOT NULL REFERENCES branches(id) ON DELETE CASCADE,
    service_id INTEGER NOT NULL REFERENCES services(id) ON DELETE CASCADE,
    UNIQUE (branch_id, service_id)
);

-- ============================================
-- SEED DATA
-- ============================================

-- Seed Permissions
INSERT INTO permissions (name, is_system) VALUES
    ('ManageUsers', TRUE),
    ('ManageRoles', TRUE),
    ('ManagePermissions', TRUE),
    ('ManageBranches', TRUE),
    ('ManageServices', TRUE),
    ('ViewDashboard', TRUE),
    ('ViewReports', TRUE)
ON CONFLICT (name) DO NOTHING;

-- Seed Roles
INSERT INTO roles (name) VALUES
    ('Admin'),
    ('Staff'),
    ('User')
ON CONFLICT (name) DO NOTHING;

-- Assign all permissions to Admin role
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p WHERE r.name = 'Admin'
ON CONFLICT DO NOTHING;

-- Assign Staff permissions
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.name = 'Staff' AND p.name IN ('ManageBranches', 'ManageServices', 'ViewDashboard', 'ViewReports')
ON CONFLICT DO NOTHING;

-- Assign User permissions
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.name = 'User' AND p.name = 'ViewDashboard'
ON CONFLICT DO NOTHING;

-- Seed Admin User (password: Admin@123 hashed with pgcrypto bcrypt)
INSERT INTO users (full_name_en, full_name_ar, email, password, is_first_login, is_verified, is_active)
VALUES (
    'System Administrator',
    'مدير النظام',
    'admin@geobankmuscat.com',
    crypt('Admin@123', gen_salt('bf')),
    FALSE,
    TRUE,
    TRUE
)
ON CONFLICT (email) DO NOTHING;

-- Assign Admin role to admin user
INSERT INTO user_roles (user_id, role_id)
SELECT u.id, r.id FROM users u, roles r
WHERE u.email = 'admin@geobankmuscat.com' AND r.name = 'Admin'
ON CONFLICT DO NOTHING;

-- Seed Services
INSERT INTO services (name, name_ar, icon_class, is_active) VALUES
    ('Cash Withdrawal', 'سحب نقدي', 'fas fa-money-bill-wave', TRUE),
    ('Cash Deposit', 'إيداع نقدي', 'fas fa-hand-holding-usd', TRUE),
    ('Money Transfer', 'تحويل الأموال', 'fas fa-exchange-alt', TRUE),
    ('Account Opening', 'فتح حساب', 'fas fa-user-plus', TRUE),
    ('Loan Services', 'خدمات القروض', 'fas fa-file-invoice-dollar', TRUE),
    ('Credit Card', 'بطاقة ائتمان', 'fas fa-credit-card', TRUE),
    ('Foreign Exchange', 'صرف العملات', 'fas fa-coins', TRUE),
    ('Safe Deposit Box', 'صندوق الأمانات', 'fas fa-lock', TRUE),
    ('Customer Service', 'خدمة العملاء', 'fas fa-headset', TRUE),
    ('Online Banking Support', 'دعم الخدمات المصرفية عبر الإنترنت', 'fas fa-laptop', TRUE);

-- Seed Branches
INSERT INTO branches (name, name_ar, type, latitude, longitude, address, address_ar, phone, working_hours_weekdays, working_hours_weekend, is_active) VALUES
    ('Bank Muscat Head Office', 'المكتب الرئيسي لبنك مسقط', 2, 23.5880000, 58.3829000, 'Airport Heights, Muscat, Oman', 'مرتفعات المطار، مسقط، عمان', '+968 24795555', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Al Khuwair Branch', 'فرع الخوير', 1, 23.5957000, 58.4126000, 'Al Khuwair, Muscat, Oman', 'الخوير، مسقط، عمان', '+968 24795556', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Ruwi Branch', 'فرع روي', 1, 23.5923000, 58.5406000, 'CBD Area, Ruwi, Muscat, Oman', 'منطقة الأعمال المركزية، روي، مسقط، عمان', '+968 24795557', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Qurum Branch', 'فرع القرم', 1, 23.5985000, 58.4850000, 'Qurum Commercial Area, Muscat, Oman', 'منطقة القرم التجارية، مسقط، عمان', '+968 24795558', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Muscat City Centre ATM', 'صراف آلي مسقط سيتي سنتر', 4, 23.5876000, 58.4012000, 'Muscat City Centre Mall, Muscat, Oman', 'مركز مسقط سيتي سنتر، مسقط، عمان', NULL, '24 Hours', '24 Hours', TRUE),
    ('Salalah Main Branch', 'فرع صلالة الرئيسي', 1, 17.0151000, 54.0924000, '23 July Street, Salalah, Oman', 'شارع 23 يوليو، صلالة، عمان', '+968 23295555', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Salalah Gardens Mall ATM', 'صراف آلي صلالة جاردنز مول', 4, 17.0239000, 54.0766000, 'Salalah Gardens Mall, Salalah, Oman', 'صلالة جاردنز مول، صلالة، عمان', NULL, '24 Hours', '24 Hours', TRUE),
    ('Sohar Branch', 'فرع صحار', 1, 24.3461000, 56.7468000, 'Al Tareef Street, Sohar, Oman', 'شارع الطريف، صحار، عمان', '+968 26845555', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Sohar Industrial Area Branch', 'فرع المنطقة الصناعية صحار', 2, 24.4012000, 56.7234000, 'Sohar Industrial Estate, Sohar, Oman', 'المنطقة الصناعية بصحار، صحار، عمان', '+968 26845556', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Nizwa Branch', 'فرع نزوى', 1, 22.9333000, 57.5333000, 'Near Nizwa Fort, Nizwa, Oman', 'بالقرب من قلعة نزوى، نزوى، عمان', '+968 25435555', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Sur Branch', 'فرع صور', 1, 22.5670000, 59.5289000, 'Main Street, Sur, Oman', 'الشارع الرئيسي، صور، عمان', '+968 25545555', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Barka Branch', 'فرع بركاء', 1, 23.6789000, 57.8877000, 'Barka Town Centre, Barka, Oman', 'وسط مدينة بركاء، بركاء، عمان', '+968 26885555', '8:00 AM - 2:00 PM', 'Closed', TRUE),
    ('Al Ghubra Service Center', 'مركز خدمات الغبرة', 3, 23.6035000, 58.4525000, 'Al Ghubra South, Muscat, Oman', 'الغبرة الجنوبية، مسقط، عمان', '+968 24795560', '9:00 AM - 4:00 PM', '9:00 AM - 1:00 PM', TRUE),
    ('Oman Avenues Mall ATM', 'صراف آلي عمان أفنيوز مول', 4, 23.5712000, 58.4154000, 'Oman Avenues Mall, Ghala, Muscat', 'عمان أفنيوز مول، غلا، مسقط', NULL, '24 Hours', '24 Hours', TRUE),
    ('Seeb Airport ATM', 'صراف آلي مطار السيب', 4, 23.5934000, 58.2844000, 'Muscat International Airport, Seeb, Oman', 'مطار مسقط الدولي، السيب، عمان', NULL, '24 Hours', '24 Hours', TRUE);

-- Seed Branch Services based on branch type
-- ATMs: Cash Withdrawal, Cash Deposit
INSERT INTO branch_services (branch_id, service_id)
SELECT b.id, s.id FROM branches b, services s
WHERE b.type = 4 AND s.name IN ('Cash Withdrawal', 'Cash Deposit')
ON CONFLICT DO NOTHING;

-- Service Centers: Customer Service, Online Banking Support, Credit Card, Account Opening
INSERT INTO branch_services (branch_id, service_id)
SELECT b.id, s.id FROM branches b, services s
WHERE b.type = 3 AND s.name IN ('Customer Service', 'Online Banking Support', 'Credit Card', 'Account Opening')
ON CONFLICT DO NOTHING;

-- Corporate: Loan Services, Foreign Exchange, Money Transfer, Account Opening, Safe Deposit Box, Customer Service
INSERT INTO branch_services (branch_id, service_id)
SELECT b.id, s.id FROM branches b, services s
WHERE b.type = 2 AND s.name IN ('Loan Services', 'Foreign Exchange', 'Money Transfer', 'Account Opening', 'Safe Deposit Box', 'Customer Service')
ON CONFLICT DO NOTHING;

-- Retail: All services
INSERT INTO branch_services (branch_id, service_id)
SELECT b.id, s.id FROM branches b, services s
WHERE b.type = 1
ON CONFLICT DO NOTHING;

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================

-- Enable RLS on all tables
ALTER TABLE permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE services ENABLE ROW LEVEL SECURITY;
ALTER TABLE branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE branch_services ENABLE ROW LEVEL SECURITY;

-- Public read access for branches, services, branch_services (for the map)
CREATE POLICY "Public read branches" ON branches FOR SELECT USING (true);
CREATE POLICY "Public read services" ON services FOR SELECT USING (true);
CREATE POLICY "Public read branch_services" ON branch_services FOR SELECT USING (true);

-- Allow all operations for authenticated requests (admin/staff via service role or anon key with custom auth)
CREATE POLICY "Allow all for anon" ON permissions FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all for anon" ON roles FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all for anon" ON role_permissions FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all for anon" ON users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all for anon" ON user_roles FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow insert/update/delete branches" ON branches FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow insert/update/delete services" ON services FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow insert/update/delete branch_services" ON branch_services FOR ALL USING (true) WITH CHECK (true);

-- ============================================
-- FUNCTION: Verify password using pgcrypto
-- ============================================
CREATE OR REPLACE FUNCTION verify_password(user_email TEXT, user_password TEXT)
RETURNS JSON AS $$
DECLARE
    found_user RECORD;
BEGIN
    SELECT id, full_name_en, full_name_ar, email, is_active, is_first_login, is_verified
    INTO found_user
    FROM users
    WHERE email = user_email AND password = crypt(user_password, password);

    IF found_user IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'Invalid email or password');
    END IF;

    IF NOT found_user.is_active THEN
        RETURN json_build_object('success', false, 'message', 'Account is deactivated');
    END IF;

    RETURN json_build_object(
        'success', true,
        'user', json_build_object(
            'id', found_user.id,
            'full_name_en', found_user.full_name_en,
            'full_name_ar', found_user.full_name_ar,
            'email', found_user.email,
            'is_active', found_user.is_active,
            'is_first_login', found_user.is_first_login,
            'is_verified', found_user.is_verified
        )
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================
-- FUNCTION: Hash password for creating/updating users
-- ============================================
CREATE OR REPLACE FUNCTION hash_password(plain_password TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN crypt(plain_password, gen_salt('bf'));
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
