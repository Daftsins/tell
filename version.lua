-- Which Tell this is, and nowhere else. KIT.md, "What Tell promises you", says what stays the same as long as the first
-- number does. NOTES.md, "A new version", says what to do then.
--   major   goes up when something that stands on the pages of KIT.md no longer holds
--   minor   with every other new version: something new came, or a fault was mended. When `major` goes up it begins at
--           0 again
--   kit     the kit's own number: an app says with it what it needs (`kit = 1`). It goes up when something is added to
--           the kit, and only together with `minor`
local version = { major = 1, minor = 0, kit = 1 }
version.text = ("%d.%d"):format(version.major, version.minor)
return version
