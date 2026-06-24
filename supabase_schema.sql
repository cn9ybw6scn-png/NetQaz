-- NetQaz.kz Supabase Schema

-- Profiles
CREATE TABLE profiles (
    id UUID REFERENCES auth.users(id) PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    full_name TEXT,
    avatar_url TEXT,
    role TEXT DEFAULT 'user' CHECK (role IN ('user', 'moderator', 'admin')),
    points INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON profiles FOR SELECT USING (true);
CREATE POLICY "Own update" ON profiles FOR UPDATE USING (auth.uid() = id);

-- Forum Posts
CREATE TABLE forum_posts (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    category TEXT NOT NULL,
    tags TEXT[] DEFAULT '{}',
    is_solved BOOLEAN DEFAULT false,
    views INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE forum_posts ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON forum_posts FOR SELECT USING (true);
CREATE POLICY "Auth insert" ON forum_posts FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Own update" ON forum_posts FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Own delete" ON forum_posts FOR DELETE USING (auth.uid() = user_id);

-- Forum Answers
CREATE TABLE forum_answers (
    id BIGSERIAL PRIMARY KEY,
    post_id BIGINT REFERENCES forum_posts(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    content TEXT NOT NULL,
    is_accepted BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE forum_answers ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON forum_answers FOR SELECT USING (true);
CREATE POLICY "Auth insert" ON forum_answers FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Own update" ON forum_answers FOR UPDATE USING (auth.uid() = user_id);

-- Courses
CREATE TABLE courses (
    id BIGSERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    level TEXT DEFAULT 'beginner' CHECK (level IN ('beginner', 'intermediate', 'advanced', 'expert')),
    is_free BOOLEAN DEFAULT true,
    lessons_count INTEGER DEFAULT 0,
    rating NUMERIC(2,1) DEFAULT 0,
    image_url TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE courses ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON courses FOR SELECT USING (true);

-- Lessons
CREATE TABLE lessons (
    id BIGSERIAL PRIMARY KEY,
    course_id BIGINT REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    order_num INTEGER NOT NULL,
    duration_min INTEGER DEFAULT 0,
    video_url TEXT,
    pdf_url TEXT,
    content TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE lessons ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON lessons FOR SELECT USING (true);

-- Lab Tasks
CREATE TABLE lab_tasks (
    id BIGSERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    difficulty TEXT DEFAULT 'easy' CHECK (difficulty IN ('easy', 'medium', 'hard')),
    platform TEXT DEFAULT 'cisco' CHECK (platform IN ('cisco', 'juniper', 'huawei')),
    initial_config TEXT,
    solution TEXT,
    hints JSONB DEFAULT '[]',
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE lab_tasks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON lab_tasks FOR SELECT USING (true);

-- Jobs
CREATE TABLE jobs (
    id BIGSERIAL PRIMARY KEY,
    company TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    location TEXT,
    salary_min INTEGER,
    salary_max INTEGER,
    required_certs TEXT[] DEFAULT '{}',
    category TEXT,
    is_remote BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE jobs ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read" ON jobs FOR SELECT USING (true);

-- Bookmarks
CREATE TABLE bookmarks (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    article_url TEXT NOT NULL,
    article_title TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(user_id, article_url)
);

ALTER TABLE bookmarks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Own read" ON bookmarks FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Own insert" ON bookmarks FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Own delete" ON bookmarks FOR DELETE USING (auth.uid() = user_id);

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO profiles (id, username, full_name)
    VALUES (NEW.id, NEW.email, COALESCE(NEW.raw_user_meta_data->>'full_name', ''));
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();
