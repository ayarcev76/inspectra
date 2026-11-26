import { Suspense } from 'react';
import { Routes as RouterRoutes, Route, Navigate, Outlet } from 'react-router-dom';
import AppLayout from './components/AppLayout';
import RouteGuard from './components/RouteGuard';
import LoadingScreen from './components/LoadingScreen';

import LoginPage from './pages/LoginPage';
import RegisterPage from './pages/RegisterPage';
import DashboardPage from './pages/DashboardPage';
import ChecklistsPage from './pages/ChecklistsPage';
import ChecklistEditorPage from './pages/ChecklistEditorPage';
import SafetyRulesPage from './pages/SafetyRulesPage';
import InspectionsPage from './pages/InspectionsPage';
import InspectionDetailPage from './pages/InspectionDetailPage';
import PlatformsPage from './pages/PlatformsPage';
import UsersPage from './pages/UsersPage';
import ProfilePage from './pages/ProfilePage';
import SettingsPage from './pages/SettingsPage';
import PlansPage from './pages/PlansPage';
import AssignmentsPage from './pages/AssignmentsPage';
import MobileAppPage from './pages/MobileAppPage';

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
        <Route path="checklists/new" element={<ChecklistEditorPage />} />
        <Route path="checklists/:id/edit" element={<ChecklistEditorPage />} />
        <Route path="checklists/:id" element={<ChecklistEditorPage />} />
        <Route path="safety-rules" element={<SafetyRulesPage />} />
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
          path="settings"
          element={
            <RouteGuard requiredRole="admin">
              <SettingsPage />
            </RouteGuard>
          }
        />
        <Route path="plans" element={<PlansPage />} />
        <Route path="assignments" element={<AssignmentsPage />} />
        <Route path="mobile-app" element={<MobileAppPage />} />
        <Route path="profile" element={<ProfilePage />} />
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </RouterRoutes>
  );
}
