import { useState } from 'react';
import { useNavigate, useLocation, Link as RouterLink } from 'react-router-dom';
import {
  Container,
  Box,
  Paper,
  Typography,
  TextField,
  Button,
  InputAdornment,
  Alert,
  Link,
} from '@mui/material';
import {
  Email as EmailIcon,
  Lock as LockIcon,
  Security as SecurityIcon,
} from '@mui/icons-material';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { authStore } from '@/stores/authStore';
import { toastStore } from '@/stores/toastStore';

const loginSchema = z.object({
  email: z.string().email('Введите корректный email'),
  password: z.string().min(1, 'Введите пароль'),
});

type LoginFormData = z.infer<typeof loginSchema>;

export default function LoginPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const [showPassword, setShowPassword] = useState(false);
  const login = authStore((s) => s.login);
  const isLoading = authStore((s) => s.isLoading);
  const error = authStore((s) => s.error);

  const from = (location.state as any)?.from?.pathname || '/';

  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<LoginFormData>({
    resolver: zodResolver(loginSchema),
    defaultValues: {
      email: 'admin@inspectra.ru',
      password: 'password',
    },
  });

  const onSubmit = async (data: LoginFormData) => {
    try {
      await login(data);
      // Сбрасываем кэш localStorage — старые записи могут содержать user без role
      localStorage.removeItem('inspectra-auth');
      toastStore.getState().addToast({ message: 'Авторизация успешна', type: 'success' });
      navigate(from, { replace: true });
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка авторизации';
      toastStore.getState().addToast({ message, type: 'error' });
    }
  };

  return (
    <Container maxWidth="sm" sx={{ minHeight: '100vh', display: 'flex', alignItems: 'center', pt: 4 }}>
      <Paper
        elevation={0}
        sx={{
          p: 4,
          width: '100%',
          borderRadius: 3,
          boxShadow: (theme) => `0 8px 32px ${theme.palette.mode === 'dark' ? 'rgba(0,0,0,0.3)' : 'rgba(0,0,0,0.1)'}`,
        }}
      >
        <Box sx={{ textAlign: 'center', mb: 4 }}>
          <Box
            sx={{
              width: 64,
              height: 64,
              borderRadius: 2,
              mx: 'auto',
              mb: 2,
              background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <SecurityIcon sx={{ fontSize: 40, color: 'white' }} />
          </Box>
          <Typography variant="h4" sx={{ fontWeight: 700, mb: 1 }}>
            Inspectra
          </Typography>
          <Typography variant="body1" color="text.secondary">
            Система инспекций производственной безопасности
          </Typography>
        </Box>

        <Box
          component="form"
          onSubmit={handleSubmit(onSubmit)}
          noValidate
          sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}
        >
          <TextField
            fullWidth
            label="Email"
            type="email"
            error={!!errors.email}
            helperText={errors.email?.message}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <EmailIcon color="action" />
                </InputAdornment>
              ),
            }}
            {...register('email')}
          />

          <TextField
            fullWidth
            label="Пароль"
            type={showPassword ? 'text' : 'password'}
            error={!!errors.password}
            helperText={errors.password?.message}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <LockIcon color="action" />
                </InputAdornment>
              ),
              endAdornment: (
                <InputAdornment position="end">
                  <Button
                    size="small"
                    onClick={() => setShowPassword(!showPassword)}
                    sx={{ textTransform: 'none' }}
                  >
                    {showPassword ? 'Скрыть' : 'Показать'}
                  </Button>
                </InputAdornment>
              ),
            }}
            {...register('password')}
          />

          {error && (
            <Alert severity="error" sx={{ mt: 1 }}>
              {error}
            </Alert>
          )}

          <Button
            type="submit"
            fullWidth
            variant="contained"
            size="large"
            disabled={isLoading}
            sx={{
              py: 1.5,
              fontSize: '1rem',
              fontWeight: 600,
              background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
              '&:hover': {
                background: `linear-gradient(135deg, #1565c0 0%, #0d47a1 100%)`,
              },
            }}
          >
            {isLoading ? 'Вход...' : 'Войти'}
          </Button>

          <Typography variant="body2" sx={{ textAlign: 'center' }}>
            Нет аккаунта?{' '}
            <Link component={RouterLink} to="/register" sx={{ fontWeight: 600 }}>
              Подать заявку на регистрацию
            </Link>
          </Typography>

          <Typography variant="caption" color="text.secondary" sx={{ textAlign: 'center' }}>
            Демо: admin@inspectra.ru / password
          </Typography>
        </Box>
      </Paper>
    </Container>
  );
}
