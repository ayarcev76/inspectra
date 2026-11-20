import { Suspense } from 'react';
import { Routes } from './routes';
import LoadingScreen from './components/LoadingScreen';
import { ToastContainer } from './stores/ToastContainer';

export default function App() {
  return (
    <Suspense fallback={<LoadingScreen />}>
      <Routes />
      <ToastContainer />
    </Suspense>
  );
}
