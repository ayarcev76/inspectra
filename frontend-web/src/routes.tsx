import { Routes as RouterRoutes, Route, Navigate, Outlet } from 'react-router-dom';
import AppLayout from './components/AppLayout';
import RouteGuard from './components/RouteGuard';

import LoginPage from './pages/LoginPage';
import RegisterPage from './pages/RegisterPage';
import DashboardPage from './pages/DashboardPage';
import ChecklistsPage from './pages/ChecklistsPage';
import ChecklistEditorPage from './pages/ChecklistEditorPage';
import InspectionsPage from './pages/InspectionsPage';
import InspectionDetailPage from './pages/InspectionDetailPage';
import InspectionCreatePage from './pages/InspectionCreatePage';
import InspectionChecklistPage from './pages/InspectionChecklistPage';
import ViolationDetailPage from './pages/ViolationDetailPage';
import OrganizationsPage from './pages/OrganizationsPage';
import ContractorsPage from './pages/ContractorsPage';
import UsersPage from './pages/UsersPage';
import ProfilePage from './pages/ProfilePage';
import SettingsPage from './pages/SettingsPage';
import NotificationsPage from './pages/NotificationsPage';
import InboxPage from './pages/InboxPage';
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
        <Route path="inspections/new" element={<InspectionCreatePage />} />
        <Route path="inspections/:id" element={<InspectionDetailPage />} />
        <Route path="inspections/:id/checklists/:checklistId" element={<InspectionChecklistPage />} />
        <Route path="inspections/:id/violations/:answerId" element={<ViolationDetailPage />} />
        <Route path="checklists" element={<ChecklistsPage />} />
        <Route path="checklists/new" element={<ChecklistEditorPage />} />
        <Route path="checklists/:id/edit" element={<ChecklistEditorPage />} />
        <Route path="checklists/:id" element={<ChecklistEditorPage />} />
        <Route path="organizations" element={<OrganizationsPage />} />
        <Route
          path="contractors"
          element={
            <RouteGuard requiredRole="admin">
              <ContractorsPage />
            </RouteGuard>
          }
        />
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
        <Route
          path="settings/notifications"
          element={
            <RouteGuard requiredRole="admin">
              <NotificationsPage />
            </RouteGuard>
          }
        />
        <Route path="notifications" element={<InboxPage />} />
        <Route path="mobile-app" element={<MobileAppPage />} />
        <Route path="profile" element={<ProfilePage />} />
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </RouterRoutes>
  );
}
