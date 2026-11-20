import { Suspense } from 'react';
import { Routes as RouterRoutes, Route, Navigate, Outlet } from 'react-router-dom';
import AppLayout from './components/AppLayout';
import RouteGuard from './components/RouteGuard';
import LoadingScreen from './components/LoadingScreen';

import LoginPage from './pages/LoginPage';
import RegisterPage from './pages/RegisterPage';
import DashboardPage from './pages/DashboardPage';
import ChecklistsPage from './pages/ChecklistsPage';
import InspectionsPage from './pages/InspectionsPage';
import InspectionDetailPage from './pages/InspectionDetailPage';
import PlatformsPage from './pages/PlatformsPage';
import UsersPage from './pages/UsersPage';
import RequestsPage from './pages/RequestsPage';

export function Routes() {
  return (
    <RouterRoutes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/register" element={<RegisterPage />} />

      <Route
        path="/"
        element={
          <RouteGuard>
            <AppLayout>
              <Outlet />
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
        <Route
          path="requests"
          element={
            <RouteGuard requiredRole="admin">
              <RequestsPage />
            </RouteGuard>
          }
        />
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </RouterRoutes>
  );
}
