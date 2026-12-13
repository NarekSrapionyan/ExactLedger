import { Outlet } from 'react-router';
import { AuthProvider } from '@/features/auth/AuthProvider';

/** Providers that need the router (sign-out and expiry navigate to /login). */
export function RootLayout() {
  return (
    <AuthProvider>
      <Outlet />
    </AuthProvider>
  );
}
