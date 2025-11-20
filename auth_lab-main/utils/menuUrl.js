const normalizeBaseUrl = (rawUrl) => {
  const url = rawUrl || process.env.PUBLIC_MENU_BASE_URL || process.env.PUBLIC_BASE_URL || process.env.APP_BASE_URL || process.env.BASE_URL || 'http://localhost:3000';
  return url.replace(/\/+$/, '');
};

const getMenuSlug = (hotel) => {
  if (!hotel) return '';
  return hotel.menuSlug || hotel._id?.toString();
};

const buildMenuUrl = (hotel) => {
  const base = normalizeBaseUrl();
  const slug = getMenuSlug(hotel);
  return `${base}/menu/${slug}`;
};

module.exports = {
  buildMenuUrl,
  getMenuSlug
};

