import path from 'node:path';

const root = import.meta.dirname;

/** @type {import('next').NextConfig} */
const nextConfig = {
  poweredByHeader: false,
  // chronix-video has its own node_modules. Resolve from ours first, so the app
  // never bundles two copies of React or Remotion.
  webpack: (config) => {
    config.resolve.modules = [path.join(root, 'node_modules'), 'node_modules'];
    return config;
  },
  async headers() {
    return [{
      source: '/:path*',
      headers: [
        { key: 'X-Content-Type-Options', value: 'nosniff' },
        { key: 'X-Frame-Options', value: 'DENY' },
        { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
      ],
    }];
  },
};

export default nextConfig;
