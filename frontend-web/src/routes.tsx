import { lazy, Suspense } from 'react';
import { Routes as RouterRoutes, Route, Navigate } from 'react-router-dom';
import AppLayout from './components/AppLayout';
import RouteGuard from './components/RouteGuard';

const LoginPage = lazy(() => import('./pages/LoginPage'));
const DashboardPage = lazy(() => import('./pages/DashboardPage'));
const ChecklistsPage = lazy(() => import('./pages/ChecklistsPage'));
const InspectionsPage = lazy(() => import('./pages/InspectionsPage'));
const InspectionDetailPage = lazy(() => import('./pages/InspectionDetailPage'));
const PlatformsPage = lazy(() => import('./pages/PlatformsPage'));
const UsersPage = lazy(() => import('./pages/UsersPage'));

export function Routes() {
  return (
    <RouterRoutes>
      <Route path="/login" element={<LoginPage />} />

      <Route
        path="/"
        element={
          <RouteGuard>
            <AppLayout>
              <DashboardPage />
            </AppLayout>
          </RouteGuard>
        }
      >
        <Route index element={<DashboardPage />} />
        <Route path="inspections" element={<InspectionsPage />} />
        <Route path="inspections/:id" element={<InspectionDetailPage />} />
        <Route path="checklists" element={<ChecklistsPage />} />
        <Route path="platforms" element={<PlatformsPage />} />
        <Route
          path="users"
          element={
            <RouteGuard requiredRole="admin">
              <UsersPage />
            </RouteGuard>
          }
        />
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </RouterRoutes>
  );
}
