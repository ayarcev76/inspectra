import { BrowserRouter, Routes, Route } from 'react-router-dom';
import { Suspense } from 'react';
import LoadingScreen from '@/components/LoadingScreen';
import LoginPage from '@/pages/LoginPage';
import RegisterPage from '@/pages/RegisterPage';
import DashboardPage from '@/pages/DashboardPage';
import InspectionsPage from '@/pages/InspectionsPage';
import InspectionDetailPage from '@/pages/InspectionDetailPage';
import ChecklistsPage from '@/pages/ChecklistsPage';
import PlatformsPage from '@/pages/PlatformsPage';
import UsersPage from '@/pages/UsersPage';
import RequestsPage from '@/pages/RequestsPage';

export default function App() {
  return (
    <BrowserRouter>
      <Suspense fallback={<LoadingScreen />}>
        <Routes>
          <Route path="/login" element={<LoginPage />} />
          <Route path="/register" element={<RegisterPage />} />
          <Route path="/" element={<DashboardPage />} />
          <Route path="/inspections" element={<InspectionsPage />} />
          <Route path="/inspections/:id" element={<InspectionDetailPage />} />
          <Route path="/checklists" element={<ChecklistsPage />} />
          <Route path="/platforms" element={<PlatformsPage />} />
          <Route path="/users" element={<UsersPage />} />
          <Route path="/requests" element={<RequestsPage />} />
        </Routes>
      </Suspense>
    </BrowserRouter>
  );
}
