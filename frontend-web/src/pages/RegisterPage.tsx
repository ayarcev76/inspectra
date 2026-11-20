import { useState } from 'react';
import { useNavigate, Link as RouterLink } from 'react-router-dom';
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
  IconButton,
  InputAdornment as InputAdornment2,
} from '@mui/material';
import {
  Email as EmailIcon,
  Lock as LockIcon,
  Person as PersonIcon,
  Visibility as VisibilityIcon,
  VisibilityOff as VisibilityOffIcon,
  Business as BusinessIcon,
} from '@mui/icons-material';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { createRegistrationRequest } from '@/api/registration';
import { toastStore } from '@/stores/toastStore';

const registerSchema = z.object({
  full_name: z.string().min(2, 'Введите ФИО (минимум 2 символа)').max(255),
  email: z.string().email('Введите корректный email'),
  manager_email: z.string().email('Введите корректный email').or(z.literal('')),
  password: z.string().min(6, 'Пароль должен содержать минимум 6 символов'),
  password_confirm: z.string(),
}).refine((data) => data.password === data.password_confirm, {
  message: 'Пароли не совпадают',
  path: ['password_confirm'],
});

type RegisterFormData = z.infer<typeof registerSchema>;

export default function RegisterPage() {
  const navigate = useNavigate();
  const [showPassword, setShowPassword] = useState(false);
  const [isLoading, setIsLoading] = useState(false);

  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<RegisterFormData>({
    resolver: zodResolver(registerSchema),
    defaultValues: {
      full_name: '',
      email: '',
      manager_email: '',
      password: '',
      password_confirm: '',
    },
  });

  const onSubmit = async (data: RegisterFormData) => {
    setIsLoading(true);
    try {
      await createRegistrationRequest({
        full_name: data.full_name,
        email: data.email,
        manager_email: data.manager_email || undefined,
        password: data.password,
        password_confirm: data.password,
      });
      toastStore.getState().addToast({
        message: 'Заявка успешно создана! Ожидайте одобрения администратора.',
        type: 'success',
      });
      navigate('/login', { replace: true });
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка при создании заявки';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setIsLoading(false);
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
              background: `linear-gradient(135deg, #f50057 0%, #c51162 100%)`,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <PersonIcon sx={{ fontSize: 40, color: 'white' }} />
          </Box>
          <Typography variant="h4" sx={{ fontWeight: 700, mb: 1 }}>
            Регистрация
          </Typography>
          <Typography variant="body1" color="text.secondary">
            Подайте заявку на вступление в систему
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
            label="ФИО"
            error={!!errors.full_name}
            helperText={errors.full_name?.message}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <PersonIcon color="action" />
                </InputAdornment>
              ),
            }}
            {...register('full_name')}
          />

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
            label="Email руководителя (необязательно)"
            type="email"
            error={!!errors.manager_email}
            helperText={errors.manager_email?.message}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <BusinessIcon color="action" />
                </InputAdornment>
              ),
            }}
            {...register('manager_email')}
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
                  <IconButton
                    onClick={() => setShowPassword(!showPassword)}
                    edge="end"
                  >
                    {showPassword ? <VisibilityOffIcon /> : <VisibilityIcon />}
                  </IconButton>
                </InputAdornment>
              ),
            }}
            {...register('password')}
          />

          <TextField
            fullWidth
            label="Подтвердите пароль"
            type={showPassword ? 'text' : 'password'}
            error={!!errors.password_confirm}
            helperText={errors.password_confirm?.message}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <LockIcon color="action" />
                </InputAdornment>
              ),
              endAdornment: (
                <InputAdornment position="end">
                  <IconButton
                    onClick={() => setShowPassword(!showPassword)}
                    edge="end"
                  >
                    {showPassword ? <VisibilityOffIcon /> : <VisibilityIcon />}
                  </IconButton>
                </InputAdornment>
              ),
            }}
            {...register('password_confirm')}
          />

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
              background: `linear-gradient(135deg, #f50057 0%, #c51162 100%)`,
              '&:hover': {
                background: `linear-gradient(135deg, #c51162 0%, #9c004d 100%)`,
              },
            }}
          >
            {isLoading ? 'Отправка...' : 'Создать заявку'}
          </Button>

          <Typography variant="body2" sx={{ textAlign: 'center' }}>
            Уже есть аккаунт?{' '}
            <Link component={RouterLink} to="/login" sx={{ fontWeight: 600 }}>
              Войти
            </Link>
          </Typography>
        </Box>
      </Paper>
    </Container>
  );
}
