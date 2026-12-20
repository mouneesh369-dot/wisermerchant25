-- =====================================================================
-- Wiser Merchant Imports And Exports Pvt. Ltd. — Supabase Setup Script
-- Run this entire script once in your Supabase Dashboard -> SQL Editor.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. OWNERS / STAFF PROFILES
CREATE TABLE IF NOT EXISTS public.owners (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    tenant_id text NOT NULL,
    email text NOT NULL,
    full_name text,
    phone text,
    role text NOT NULL DEFAULT 'owner',
    business_name text DEFAULT 'Wiser Merchant Imports And Exports Pvt. Ltd.',
    business_address text DEFAULT '8-2-57/58, Sri Nagar Colony, Punjagutta, Hyderabad - 500082',
    address text DEFAULT '8-2-57/58, Sri Nagar Colony, Punjagutta, Hyderabad - 500082',
    pincode text DEFAULT '500082',
    plan text DEFAULT 'Pro',
    preferred_store_name text DEFAULT 'Wiser Merchant Imports And Exports Pvt. Ltd.',
    preferred_address text DEFAULT '8-2-57/58, Sri Nagar Colony, Punjagutta, Hyderabad - 500082',
    store_gstin text DEFAULT '36AADCW8579J1ZJ',
    billed_by_name text DEFAULT 'Wiser Merchant Imports And Exports Pvt. Ltd.',
    preferred_logo text,
    bill_note text,
    preferred_bill_format text DEFAULT 'A4',
    allow_employee_analysis boolean DEFAULT false,
    whatsapp_gateway_url text,
    whatsapp_gateway_token text,
    created_at timestamptz DEFAULT now()
);

-- 2. EMPLOYEE LOGIN LOGS
CREATE TABLE IF NOT EXISTS public.employee_logs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id uuid REFERENCES public.owners(id) ON DELETE CASCADE,
    tenant_id text NOT NULL,
    login_time timestamptz DEFAULT now(),
    logout_time timestamptz,
    created_at timestamptz DEFAULT now()
);

-- 3. PRODUCT CATEGORIES (TABS)
CREATE TABLE IF NOT EXISTS public.product_tabs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    name text NOT NULL,
    sort_order integer DEFAULT 0,
    created_at timestamptz DEFAULT now()
);

-- 4. PRODUCTS / INVENTORY
CREATE TABLE IF NOT EXISTS public.products (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    tab_id uuid REFERENCES public.product_tabs(id) ON DELETE SET NULL,
    name text NOT NULL,
    upc text,
    hsn_number text,
    price numeric(12,2) NOT NULL DEFAULT 0,
    stock integer NOT NULL DEFAULT 0,
    is_in_house boolean DEFAULT false,
    image_data text,
    created_at timestamptz DEFAULT now()
);

-- 5. BILLS (SALES)
CREATE TABLE IF NOT EXISTS public.bills (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    created_by uuid REFERENCES public.owners(id) ON DELETE SET NULL,
    bill_number text,
    subtotal numeric(12,2) NOT NULL DEFAULT 0,
    discount_type text DEFAULT 'none',
    discount_value numeric(12,2) DEFAULT 0,
    final_amount numeric(12,2) NOT NULL DEFAULT 0,
    payment_mode text DEFAULT 'CASH',
    customer_name text,
    customer_phone text,
    customer_gstin text,
    customer_address text,
    place_of_supply text DEFAULT '36',
    gst_type text DEFAULT 'CGST_SGST',
    bill_title text DEFAULT 'TAX INVOICE',
    is_undone boolean DEFAULT false,
    undo_notes text,
    created_at timestamptz DEFAULT now()
);

-- 6. BILL LINE ITEMS
CREATE TABLE IF NOT EXISTS public.bill_items (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    bill_id uuid REFERENCES public.bills(id) ON DELETE CASCADE,
    tenant_id text NOT NULL,
    product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
    product_name text NOT NULL,
    hsn_number text,
    quantity integer NOT NULL DEFAULT 1,
    free_qty integer NOT NULL DEFAULT 0,
    price numeric(12,2) NOT NULL DEFAULT 0,
    created_at timestamptz DEFAULT now()
);

-- 7. CUSTOMERS (KHATA)
CREATE TABLE IF NOT EXISTS public.customers (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    name text NOT NULL,
    phone text,
    gstin text,
    address text,
    amount numeric(12,2) DEFAULT 0,
    amount_type text,
    notes text,
    created_at timestamptz DEFAULT now()
);

-- 8. SUPPLIERS
CREATE TABLE IF NOT EXISTS public.suppliers (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    name text NOT NULL,
    phone text,
    gstin text,
    address text,
    amount numeric(12,2) DEFAULT 0,
    amount_type text,
    notes text,
    created_at timestamptz DEFAULT now()
);

-- 9. INWARD PURCHASE SLIPS
CREATE TABLE IF NOT EXISTS public.purchase_slips (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    created_by uuid REFERENCES public.owners(id) ON DELETE SET NULL,
    supplier_name text NOT NULL,
    supplier_phone text,
    supplier_gstin text,
    supplier_address text,
    invoice_date date,
    invoice_number text,
    entry_date date NOT NULL DEFAULT CURRENT_DATE,
    payment_mode text DEFAULT 'CASH',
    total_amount numeric(12,2) DEFAULT 0,
    created_at timestamptz DEFAULT now()
);

-- 10. PURCHASE SLIP ITEMS
CREATE TABLE IF NOT EXISTS public.purchase_slip_items (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    purchase_slip_id uuid REFERENCES public.purchase_slips(id) ON DELETE CASCADE,
    tenant_id text NOT NULL,
    upc text,
    product_name text NOT NULL,
    hsn_number text,
    bought_qty integer NOT NULL DEFAULT 0,
    free_qty integer NOT NULL DEFAULT 0,
    total_qty integer NOT NULL DEFAULT 0,
    expiry_date date,
    bought_price numeric(12,2) DEFAULT 0,
    selling_price numeric(12,2) DEFAULT 0,
    discount numeric(12,2) DEFAULT 0,
    amount numeric(12,2) DEFAULT 0,
    created_at timestamptz DEFAULT now()
);

-- 11. LEDGER TRANSACTIONS (CUSTOMERS & SUPPLIERS)
CREATE TABLE IF NOT EXISTS public.ledger_transactions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id text NOT NULL,
    entity_type text NOT NULL,
    entity_id uuid NOT NULL,
    transaction_type text NOT NULL,
    amount numeric(12,2) NOT NULL DEFAULT 0,
    transaction_date date NOT NULL DEFAULT CURRENT_DATE,
    notes text,
    created_at timestamptz DEFAULT now()
);

-- =====================================================================
-- HELPER FUNCTIONS FOR TENANT ISOLATION & PHONE LOGIN LOOKUP
-- =====================================================================

CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT tenant_id FROM public.owners WHERE id = auth.uid() LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.get_login_email_by_phone(p_phone text)
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT email FROM public.owners WHERE phone = trim(p_phone) LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION public.get_login_email_by_phone(text) TO anon, authenticated;

-- =====================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =====================================================================

ALTER TABLE public.owners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.employee_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_tabs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bill_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.suppliers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.purchase_slips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.purchase_slip_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ledger_transactions ENABLE ROW LEVEL SECURITY;

-- Owners: users can read/update same-tenant profiles, and insert their own or employee profile
DROP POLICY IF EXISTS "owners_tenant_all" ON public.owners;
CREATE POLICY "owners_tenant_all" ON public.owners
    FOR ALL TO authenticated
    USING (id = auth.uid() OR tenant_id = public.current_tenant_id())
    WITH CHECK (id = auth.uid() OR tenant_id = public.current_tenant_id());

-- Tenant-scoped policies for all other tables
DO $$
DECLARE
    tbl text;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'employee_logs',
        'product_tabs',
        'products',
        'bills',
        'bill_items',
        'customers',
        'suppliers',
        'purchase_slips',
        'purchase_slip_items',
        'ledger_transactions'
    ]
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS "%s_tenant_all" ON public.%I;', tbl, tbl);
        EXECUTE format(
            'CREATE POLICY "%s_tenant_all" ON public.%I FOR ALL TO authenticated USING (tenant_id = public.current_tenant_id()) WITH CHECK (tenant_id = public.current_tenant_id());',
            tbl, tbl
        );
    END LOOP;
END $$;

-- Enable Supabase Realtime for live dashboard/sales updates on bills
ALTER PUBLICATION supabase_realtime ADD TABLE public.bills;

-- =====================================================================
-- STEP AFTER CREATING YOUR FIRST AUTH USER IN SUPABASE:
-- 1. Go to Authentication -> Users -> Add user -> Create new user
--    (e.g. email: wisermerchant@gmail.com, password: GENIUS@25, Auto Confirm User = ON)
-- 2. Replace 'wisermerchant@gmail.com' below with that email and run:
--
-- INSERT INTO public.owners (id, tenant_id, email, full_name, phone, role)
-- SELECT id, 'WISER001', email, 'Wiser Merchant Imports And Exports Pvt. Ltd.', '9441173522', 'owner'
-- FROM auth.users
-- WHERE email = 'wisermerchant@gmail.com'
-- ON CONFLICT (id) DO NOTHING;
-- =====================================================================
