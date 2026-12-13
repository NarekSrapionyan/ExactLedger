import { zodResolver } from '@hookform/resolvers/zod';
import { useState } from 'react';
import { useForm } from 'react-hook-form';
import { Navigate, useLocation, useNavigate } from 'react-router';
import { z } from 'zod';
import { toApiError } from '@/api/errors';
import { homePathFor } from '@/components/shell/navigation';
import { Button, IconButton } from '@/components/ui/Button';
import { Field, Input } from '@/components/ui/Field';
import { Banner } from '@/components/ui/Layout';
import { LogoMark } from '@/components/shell/Logo';
import { ThemeToggle } from '@/components/shell/ThemeToggle';
import { useAuth } from './authContext';

// Mirrors the backend's login validation (AuthenticationEndpoints: username ≤ 64, password ≤ 256).
const schema = z.object({
  username: z.string().trim().min(1, 'Enter your username.').max(64, 'Usernames are at most 64 characters.'),
  password: z.string().min(1, 'Enter your password.').max(256, 'Passwords are at most 256 characters.'),
});
type LoginForm = z.infer<typeof schema>;

interface LocationState {
  from?: string;
  reason?: 'signed-out' | 'expired';
}

/** The sign-in screen: a single, centred form. */
export function LoginPage() {
  const { session, signIn } = useAuth();
  const navigate = useNavigate();
  const state = (useLocation().state ?? {}) as LocationState;
  const [failure, setFailure] = useState<'invalid' | 'rate-limited' | 'unavailable' | null>(null);
  const [showPassword, setShowPassword] = useState(false);
  const { register, handleSubmit, formState } = useForm<LoginForm>({ resolver: zodResolver(schema), defaultValues: { username: '', password: '' } });

  if (session) {
    return <Navigate to={state.from ?? homePathFor(session.identity.roles)} replace />;
  }

  const onSubmit = handleSubmit(async ({ username, password }) => {
    setFailure(null);
    try {
      await signIn(username, password);
      void navigate(state.from ?? '/', { replace: true });
    } catch (error) {
      const problem = toApiError(error);
      setFailure(problem.status === 401 ? 'invalid' : problem.status === 429 ? 'rate-limited' : 'unavailable');
    }
  });

  return (
    <div className="relative flex min-h-screen flex-col bg-background px-5 py-8">
      <ThemeToggle className="absolute right-4 top-4" />
      <div className="m-auto w-full max-w-[360px]">
        <LogoMark className="h-9 w-9" />
        <h1 className="mt-6 text-headline-lg text-on-surface">Sign in to ExactLedger</h1>
        <p className="mt-1.5 text-body-md text-on-surface-variant">Use the account your administrator gave you.</p>

        <div className="mt-6 space-y-3 empty:hidden" aria-live="polite">
          {state.reason === 'expired' && !failure && (
            <Banner tone="warning" title="Session expired">Your session ended after its 30-minute limit. Sign in again to resume.</Banner>
          )}
          {failure === 'invalid' && <Banner tone="error" title="Invalid credentials">Username or password did not match an active account.</Banner>}
          {failure === 'rate-limited' && <Banner tone="error" title="Too many attempts">Sign-in is paused for this network for one minute. Try again shortly.</Banner>}
          {failure === 'unavailable' && <Banner tone="error" title="Sign-in is unavailable">The ExactLedger API could not be reached. Try again in a moment.</Banner>}
        </div>

        <form className="mt-6 flex flex-col gap-4" onSubmit={(event) => void onSubmit(event)} noValidate>
          <Field label="Username" error={formState.errors.username?.message}>
            {({ id, describedBy, invalid }) => (
              <Input id={id} aria-describedby={describedBy} invalid={invalid} autoComplete="username" autoCapitalize="none" spellCheck={false} {...register('username')} />
            )}
          </Field>
          <Field label="Password" error={formState.errors.password?.message}>
            {({ id, describedBy, invalid }) => (
              <div className="relative">
                <Input id={id} aria-describedby={describedBy} invalid={invalid} type={showPassword ? 'text' : 'password'} autoComplete="current-password" className="pr-10" {...register('password')} />
                <IconButton
                  icon={showPassword ? 'visibility_off' : 'visibility'}
                  label={showPassword ? 'Hide password' : 'Show password'}
                  onClick={() => setShowPassword((value) => !value)}
                  className="absolute right-0.5 top-1/2 h-8 w-8 -translate-y-1/2"
                />
              </div>
            )}
          </Field>
          <Button type="submit" size="lg" fullWidth className="mt-2" loading={formState.isSubmitting} loadingText="Verifying session…">
            Sign in
          </Button>
        </form>
        <p className="mt-8 text-body-sm text-on-surface-variant">Access and roles are managed by your organization&apos;s administrator.</p>
      </div>
    </div>
  );
}
