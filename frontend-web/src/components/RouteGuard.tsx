import { ReactNode } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { authStore } from '@/stores/authStore';
import LoadingScreen from './LoadingScreen';

interface RouteGuardProps {
  children: ReactNode;
  requiredRole?: string;
}

export default function RouteGuard({ children, requiredRole }: RouteGuardProps) {
  const { isAuthenticated, isLoading, user } = authStore();
  const location = useLocation();

  if (isLoading) {
    return <LoadingScreen />;
  }

  if (!isAuthenticated) {
    return <Navigate to="/login" state={{ from: location }} replace />;
  }

  if (requiredRole) {
    const userRole = (user as any)?.role;
    if (userRole !== requiredRole) {
      return <Navigate to="/" replace />;
    }
  }

  return <>{children}</>;
}
