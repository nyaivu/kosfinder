-- 001_init.sql: Skema awal tabel kos dan kebijakan Row Level Security (RLS)

CREATE TABLE IF NOT EXISTS public.kos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL CHECK (char_length(trim(name)) > 0),
    area TEXT NOT NULL CHECK (char_length(trim(area)) > 0),
    monthly_price INTEGER NOT NULL CHECK (monthly_price > 0),
    facilities TEXT[] NOT NULL DEFAULT '{}',
    is_available BOOLEAN NOT NULL DEFAULT true,
    description TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_kos_owner_id ON public.kos (owner_id);
CREATE INDEX IF NOT EXISTS idx_kos_monthly_price ON public.kos (monthly_price);

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_kos_updated_at ON public.kos;
CREATE TRIGGER trg_kos_updated_at
    BEFORE UPDATE ON public.kos
    FOR EACH ROW
    EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.kos ENABLE ROW LEVEL SECURITY;

-- Semua pengguna (pencari kos tanpa login & pengguna login) dapat melihat daftar dan detail kos
CREATE POLICY "kos_select_public"
    ON public.kos
    FOR SELECT
    TO anon, authenticated
    USING (true);

-- Hanya pemilik terautentikasi yang dapat menambahkan kos atas nama owner_id miliknya sendiri
CREATE POLICY "kos_insert_own"
    ON public.kos
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = owner_id);

-- Hanya pemilik asli yang dapat mengubah data kos miliknya sendiri
CREATE POLICY "kos_update_own"
    ON public.kos
    FOR UPDATE
    TO authenticated
    USING (auth.uid() = owner_id)
    WITH CHECK (auth.uid() = owner_id);

-- Hanya pemilik asli yang dapat menghapus data kos miliknya sendiri
CREATE POLICY "kos_delete_own"
    ON public.kos
    FOR DELETE
    TO authenticated
    USING (auth.uid() = owner_id);
