import type { ReactNode } from 'react';

export const metadata = {
  title: 'Lead Agent Dashboard',
  description: 'Leads by score, conversion rate and AI response time',
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body style={{ margin: 0, fontFamily: 'system-ui, -apple-system, Segoe UI, Roboto, sans-serif', background: '#0b1220', color: '#e8eef7' }}>
        {children}
      </body>
    </html>
  );
}
