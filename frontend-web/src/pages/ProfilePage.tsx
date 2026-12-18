import { useState, useCallback, useEffect, useRef } from 'react';
import {
  Box,
  Paper,
  Typography,
  Grid,
  TextField,
  Button,
  Tabs,
  Tab,
  Avatar,
  Chip,
  Divider,
  Alert,
  Snackbar,
  InputAdornment,
  IconButton,
  Stack,
  useTheme,
  alpha,
} from '@mui/material';
import {
  Person as PersonIcon,
  Lock as LockIcon,
  Notifications as NotificationsIcon,
  Save as SaveIcon,
  Edit as EditIcon,
  Visibility as VisibilityIcon,
  VisibilityOff as VisibilityOffIcon,
  CheckCircle as CheckCircleIcon,
  Badge as BadgeIcon,
  Email as EmailIcon,
  Security as SecurityIcon,
  History as HistoryIcon,
} from '@mui/icons-material';
import { authStore } from '@/stores/authStore';
import { toastStore } from '@/stores/toastStore';
import { UserRole } from '@/types/common';
import { getMyProfile, updateMyProfile, changePassword } from '@/api/users';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';

const roleLabels: Record<UserRole, string> = {
  admin: 'Администратор',
  inspector: 'Инспектор',
  coordinator: 'Координатор',
  scheduler: 'Планировщик',
};

interface TabPanelProps {
  children?: React.ReactNode;
  index: number;
  value: number;
}

function TabPanel(props: TabPanelProps) {
  const { children, value, index, ...other } = props;

  return (
    <div
      role="tabpanel"
      hidden={value !== index}
      id={`profile-tabpanel-${index}`}
      aria-labelledby={`profile-tab-${index}`}
      style={{ ...other }}
    >
      {value === index && <Box sx={{ px: 3, py: 3 }}>{children}</Box>}
    </div>
  );
}

export default function ProfilePage() {
  const theme = useTheme();
  const { user, setUser } = authStore();

  const [tabValue, setTabValue] = useState(0);
  const [isEditing, setIsEditing] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [showNewPassword, setShowNewPassword] = useState(false);

  // Основные данные (только поля, которые принимает backend)
  const [formData, setFormData] = useState({
    full_name: user?.full_name || '',
    email: user?.email || '',
    manager_email: user?.manager_email || '',
  });

  const isEditingRef = useRef(isEditing);
  isEditingRef.current = isEditing;

  const loadProfile = useCallback(async () => {
    if (isEditingRef.current) return;
    try {
      const profile = await getMyProfile();
      setUser({ ...(authStore.getState().user ?? profile), ...profile });
      setFormData({
        full_name: profile.full_name || '',
        email: profile.email || '',
        manager_email: profile.manager_email || '',
      });
    } catch {
      // Оставляем данные из сессии, если профиль не запросился
    }
  }, [setUser]);

  useEffect(() => {
    void loadProfile();
  }, [loadProfile]);

  useRefreshOnFocus(loadProfile);

  // Смена пароля
  const [passwordData, setPasswordData] = useState({
    current: '',
    new: '',
    confirm: '',
  });

  const [saveSuccess, setSaveSuccess] = useState(false);
  const [passwordSuccess, setPasswordSuccess] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);

  const handleTabChange = useCallback((_: React.ChangeEvent<{}>, newValue: number) => {
    setTabValue(newValue);
  }, []);

  const handleInputChange = useCallback((field: string) => (e: React.ChangeEvent<HTMLInputElement>) => {
    setFormData((prev) => ({ ...prev, [field]: e.target.value }));
  }, []);

  const handlePasswordChange = useCallback((field: string) => (e: React.ChangeEvent<HTMLInputElement>) => {
    setPasswordData((prev) => ({ ...prev, [field]: e.target.value }));
  }, []);

  const handleSave = useCallback(async () => {
    if (!formData.full_name.trim()) {
      setSaveError('Укажите ФИО');
      return;
    }

    try {
      const updated = await updateMyProfile({
        full_name: formData.full_name,
        email: formData.email,
        manager_email: formData.manager_email || undefined,
      });
      setUser({ ...user!, ...updated });
      setIsEditing(false);
      setSaveSuccess(true);
      setSaveError(null);
      toastStore.getState().addToast({ message: 'Данные сохранены', type: 'success' });
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка сохранения';
      setSaveError(message);
      toastStore.getState().addToast({ message, type: 'error' });
    }
  }, [formData, user]);

  const handleChangePassword = useCallback(async () => {
    if (!passwordData.current) {
      setSaveError('Введите текущий пароль');
      return;
    }
    if (passwordData.new.length < 6) {
      setSaveError('Новый пароль должен содержать минимум 6 символов');
      return;
    }
    if (passwordData.new !== passwordData.confirm) {
      setSaveError('Пароли не совпадают');
      return;
    }

    try {
      await changePassword({
        current_password: passwordData.current,
        new_password: passwordData.new,
      });
      setPasswordData({ current: '', new: '', confirm: '' });
      setPasswordSuccess(true);
      setSaveError(null);
      toastStore.getState().addToast({ message: 'Пароль изменён', type: 'success' });
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка смены пароля';
      setSaveError(message);
      toastStore.getState().addToast({ message, type: 'error' });
    }
  }, [passwordData]);

  const handleCloseSnackbar = useCallback(() => {
    setSaveSuccess(false);
    setPasswordSuccess(false);
    setSaveError(null);
  }, []);

  return (
    <Box>
      {/* Шапка профиля */}
      <Box
        sx={{
          mb: 3,
          display: 'flex',
          alignItems: 'center',
          gap: 2,
          p: { xs: 2, md: 3 },
          borderRadius: 3,
          background: 'linear-gradient(135deg, #1565c0 0%, #1e88e5 50%, #42a5f5 100%)',
          color: '#fff',
          boxShadow: '0 8px 24px rgba(21, 101, 192, 0.30)',
          flexWrap: 'wrap',
        }}
      >
        <Avatar
          sx={{
            width: 72,
            height: 72,
            bgcolor: 'rgba(255,255,255,0.2)',
            border: '2px solid rgba(255,255,255,0.4)',
            color: 'white',
            fontSize: '1.5rem',
            fontWeight: 700,
            boxShadow: '0 4px 12px rgba(0,0,0,0.15)',
          }}
        >
          {user?.full_name
            .split(' ')
            .filter(Boolean)
            .map((n) => n.charAt(0).toUpperCase())
            .join('')
            .slice(0, 2)}
        </Avatar>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 700, color: '#fff', fontFamily: "'Manrope', sans-serif" }}>
            {user?.full_name || 'Пользователь'}
          </Typography>
          <Box sx={{ display: 'flex', gap: 1, mt: 0.5, flexWrap: 'wrap' }}>
            <Chip
              label={user?.email}
              size="small"
              variant="outlined"
              icon={<EmailIcon sx={{ fontSize: 14 }} />}
              sx={{ fontSize: '0.75rem', color: '#fff', borderColor: 'rgba(255,255,255,0.5)' }}
            />
            {user?.roles?.map((role) => (
              <Chip
                key={role}
                label={roleLabels[role]}
                size="small"
                sx={{
                  fontSize: '0.75rem',
                  bgcolor: 'rgba(255,255,255,0.2)',
                  color: '#fff',
                  borderColor: 'rgba(255,255,255,0.5)',
                }}
              />
            ))}
          </Box>
        </Box>
      </Box>

      {/* Табы */}
      <Paper
        elevation={0}
        sx={{
          borderRadius: 3,
          border: `1px solid ${theme.palette.divider}`,
          overflow: 'hidden',
          background: 'white',
          boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
        }}
      >
        <Box sx={{ borderBottom: 1, borderColor: 'divider' }}>
          <Tabs
            value={tabValue}
            onChange={handleTabChange}
            sx={{
              '& .MuiTab-root': {
                minHeight: 56,
                fontSize: '0.9rem',
                fontWeight: 500,
                textTransform: 'none',
                fontFamily: "'Manrope', sans-serif",
              },
            }}
          >
            <Tab
              icon={<PersonIcon sx={{ fontSize: 20 }} />}
              iconPosition="start"
              label="Основные данные"
              id="profile-tab-0"
            />
            <Tab
              icon={<LockIcon sx={{ fontSize: 20 }} />}
              iconPosition="start"
              label="Безопасность"
              id="profile-tab-1"
            />
            <Tab
              icon={<NotificationsIcon sx={{ fontSize: 20 }} />}
              iconPosition="start"
              label="Уведомления"
              id="profile-tab-2"
            />
          </Tabs>
        </Box>

        {/* Вкладка: Основные данные */}
        <TabPanel value={tabValue} index={0}>
          <Grid container spacing={3}>
            <Grid item xs={12}>
              <Typography variant="subtitle2" sx={{ fontWeight: 600, color: 'text.secondary', mb: 1, textTransform: 'uppercase', letterSpacing: '0.05em', fontSize: '0.7rem' }}>
                Личная информация
              </Typography>
            </Grid>

            <Grid item xs={12} sm={6}>
              <TextField
                fullWidth
                label="ФИО"
                value={formData.full_name}
                onChange={handleInputChange('full_name')}
                disabled={!isEditing}
                InputProps={{
                  startAdornment: (
                    <InputAdornment position="start">
                      <PersonIcon sx={{ fontSize: 18, color: 'text.disabled' }} />
                    </InputAdornment>
                  ),
                }}
              />
            </Grid>
            <Grid item xs={12} sm={6}>
              <TextField
                fullWidth
                label="Email"
                value={formData.email}
                onChange={handleInputChange('email')}
                disabled={!isEditing}
                type="email"
                InputProps={{
                  startAdornment: (
                    <InputAdornment position="start">
                      <EmailIcon sx={{ fontSize: 18, color: 'text.disabled' }} />
                    </InputAdornment>
                  ),
                }}
              />
            </Grid>
            <Grid item xs={12} sm={6}>
              <TextField
                fullWidth
                label="Email руководителя"
                value={formData.manager_email}
                onChange={handleInputChange('manager_email')}
                disabled={!isEditing}
                type="email"
                InputProps={{
                  startAdornment: (
                    <InputAdornment position="start">
                      <EmailIcon sx={{ fontSize: 18, color: 'text.disabled' }} />
                    </InputAdornment>
                  ),
                }}
              />
            </Grid>

            <Grid item xs={12}>
              <Divider sx={{ my: 1 }} />
              <Typography variant="subtitle2" sx={{ fontWeight: 600, color: 'text.secondary', mb: 1, textTransform: 'uppercase', letterSpacing: '0.05em', fontSize: '0.7rem' }}>
                Роли и доступ
              </Typography>
            </Grid>

            <Grid item xs={12}>
              <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap' }}>
                {(user?.roles || []).map((role) => (
                  <Chip
                    key={role}
                    label={roleLabels[role]}
                    color={role === 'admin' ? 'secondary' : 'primary'}
                    variant={role === 'admin' ? 'filled' : 'outlined'}
                    icon={<BadgeIcon sx={{ fontSize: 16 }} />}
                    sx={{ fontSize: '0.8rem', height: 32 }}
                  />
                ))}
              </Box>
            </Grid>

            <Grid item xs={12}>
              <Divider sx={{ my: 1 }} />
              <Typography variant="subtitle2" sx={{ fontWeight: 600, color: 'text.secondary', mb: 1, textTransform: 'uppercase', letterSpacing: '0.05em', fontSize: '0.7rem' }}>
                Активность
              </Typography>
            </Grid>

            <Grid item xs={12} sm={4}>
              <Paper
                elevation={0}
                sx={{
                  p: 2,
                  borderRadius: 2,
                  border: `1px solid ${theme.palette.divider}`,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 1.5,
                }}
              >
                <HistoryIcon sx={{ color: 'text.disabled' }} />
                <Box>
                  <Typography variant="body2" sx={{ fontWeight: 600 }}>
                    {user?.created_at
                      ? new Date(user.created_at).toLocaleDateString('ru-RU')
                      : '—'}
                  </Typography>
                  <Typography variant="caption" color="text.secondary">
                    Дата регистрации
                  </Typography>
                </Box>
              </Paper>
            </Grid>

            <Grid item xs={12} sm={4}>
              <Paper
                elevation={0}
                sx={{
                  p: 2,
                  borderRadius: 2,
                  border: `1px solid ${theme.palette.divider}`,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 1.5,
                }}
              >
                <SecurityIcon sx={{ color: 'text.disabled' }} />
                <Box>
                  <Typography variant="body2" sx={{ fontWeight: 600 }}>
                    {user?.last_login
                      ? new Date(user.last_login).toLocaleString('ru-RU', {
                          day: '2-digit',
                          month: '2-digit',
                          year: 'numeric',
                          hour: '2-digit',
                          minute: '2-digit',
                        })
                      : 'Не входил'}
                  </Typography>
                  <Typography variant="caption" color="text.secondary">
                    Последний вход
                  </Typography>
                </Box>
              </Paper>
            </Grid>

            <Grid item xs={12}>
              <Box sx={{ display: 'flex', justifyContent: 'flex-end', mt: 2 }}>
                {isEditing ? (
                  <Stack direction="row" spacing={1.5}>
                    <Button onClick={() => { setIsEditing(false); setSaveError(null); }}>
                      Отмена
                    </Button>
                    <Button
                      variant="contained"
                      startIcon={<SaveIcon />}
                      onClick={handleSave}
                      sx={{
                        background: `linear-gradient(135deg, ${theme.palette.primary.main} 0%, ${theme.palette.primary.dark} 100%)`,
                      }}
                    >
                      Сохранить
                    </Button>
                  </Stack>
                ) : (
                  <Button
                    variant="outlined"
                    startIcon={<EditIcon />}
                    onClick={() => setIsEditing(true)}
                  >
                    Редактировать
                  </Button>
                )}
              </Box>
            </Grid>
          </Grid>
        </TabPanel>

        {/* Вкладка: Безопасность */}
        <TabPanel value={tabValue} index={1}>
          <Box sx={{ maxWidth: 480 }}>
            <Typography variant="body2" color="text.secondary" sx={{ mb: 3 }}>
              Измените пароль для защиты учётной записи. Используйте комбинацию букв, цифр и спецсимволов.
            </Typography>

            <TextField
              fullWidth
              label="Текущий пароль"
              type={showPassword ? 'text' : 'password'}
              value={passwordData.current}
              onChange={handlePasswordChange('current')}
              sx={{ mb: 2 }}
              InputProps={{
                endAdornment: (
                  <InputAdornment position="end">
                    <IconButton onClick={() => setShowPassword(!showPassword)} edge="end">
                      {showPassword ? <VisibilityOffIcon /> : <VisibilityIcon />}
                    </IconButton>
                  </InputAdornment>
                ),
              }}
            />
            <TextField
              fullWidth
              label="Новый пароль"
              type={showNewPassword ? 'text' : 'password'}
              value={passwordData.new}
              onChange={handlePasswordChange('new')}
              helperText="Минимум 6 символов"
              sx={{ mb: 2 }}
              InputProps={{
                endAdornment: (
                  <InputAdornment position="end">
                    <IconButton onClick={() => setShowNewPassword(!showNewPassword)} edge="end">
                      {showNewPassword ? <VisibilityOffIcon /> : <VisibilityIcon />}
                    </IconButton>
                  </InputAdornment>
                ),
              }}
            />
            <TextField
              fullWidth
              label="Подтвердите пароль"
              type={showNewPassword ? 'text' : 'password'}
              value={passwordData.confirm}
              onChange={handlePasswordChange('confirm')}
              error={!!(passwordData.confirm && passwordData.new !== passwordData.confirm)}
              helperText={passwordData.confirm && passwordData.new !== passwordData.confirm ? 'Пароли не совпадают' : ''}
              sx={{ mb: 3 }}
              InputProps={{
                endAdornment: (
                  <InputAdornment position="end">
                    <IconButton onClick={() => setShowNewPassword(!showNewPassword)} edge="end">
                      {showNewPassword ? <VisibilityOffIcon /> : <VisibilityIcon />}
                    </IconButton>
                  </InputAdornment>
                ),
              }}
            />

            <Button
              variant="contained"
              startIcon={<SaveIcon />}
              onClick={handleChangePassword}
              sx={{
                background: `linear-gradient(135deg, ${theme.palette.primary.main} 0%, ${theme.palette.primary.dark} 100%)`,
              }}
            >
              Сменить пароль
            </Button>
          </Box>
        </TabPanel>

        {/* Вкладка: Уведомления */}
        <TabPanel value={tabValue} index={2}>
          <Box sx={{ maxWidth: 480 }}>
            <Typography variant="body2" color="text.secondary" sx={{ mb: 3 }}>
              Настройте способы и тип уведомлений, которые вы хотите получать от системы.
            </Typography>

            <Stack spacing={2.5}>
              {[
                { label: 'Новые инспекции', desc: 'Уведомлять о создании новых инспекций', enabled: true },
                { label: 'Статус инспекций', desc: 'Изменения статуса ваших инспекций', enabled: true },
                { label: 'Нарушения', desc: 'Обнаружение новых нарушений', enabled: true },
                { label: 'Заявки', desc: 'Новые заявки на обработку', enabled: false },
                { label: 'Отчёты', desc: 'Еженедельные сводки по email', enabled: false },
              ].map((item) => (
                <Box
                  key={item.label}
                  sx={{
                    p: 2,
                    borderRadius: 2,
                    border: `1px solid ${theme.palette.divider}`,
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    backgroundColor: item.enabled ? alpha(theme.palette.primary.main, 0.02) : 'transparent',
                  }}
                >
                  <Box>
                    <Typography variant="body2" sx={{ fontWeight: 600 }}>{item.label}</Typography>
                    <Typography variant="caption" color="text.secondary">{item.desc}</Typography>
                  </Box>
                  <Box
                    sx={{
                      width: 44,
                      height: 24,
                      borderRadius: 12,
                      backgroundColor: item.enabled ? theme.palette.primary.main : '#cbd5e1',
                      display: 'flex',
                      alignItems: 'center',
                      px: 0.5,
                      justifyContent: 'flex-end',
                      cursor: 'pointer',
                      transition: 'background-color 0.2s',
                    }}
                  >
                    <Box
                      sx={{
                        width: 18,
                        height: 18,
                        borderRadius: '50%',
                        backgroundColor: 'white',
                        boxShadow: '0 1px 3px rgba(0,0,0,0.15)',
                      }}
                    />
                  </Box>
                </Box>
              ))}
            </Stack>
          </Box>
        </TabPanel>
      </Paper>

      {/* Toast уведомления */}
      <Snackbar
        open={saveSuccess}
        autoHideDuration={3000}
        onClose={handleCloseSnackbar}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
      >
        <Alert severity="success" icon={<CheckCircleIcon />} onClose={handleCloseSnackbar}>
          Данные успешно сохранены
        </Alert>
      </Snackbar>

      <Snackbar
        open={passwordSuccess}
        autoHideDuration={3000}
        onClose={handleCloseSnackbar}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
      >
        <Alert severity="success" icon={<CheckCircleIcon />} onClose={handleCloseSnackbar}>
          Пароль успешно изменён
        </Alert>
      </Snackbar>

      {saveError && (
        <Snackbar
          open={!!saveError}
          autoHideDuration={4000}
          onClose={() => setSaveError(null)}
          anchorOrigin={{ vertical: 'top', horizontal: 'center' }}
        >
          <Alert severity="error" onClose={() => setSaveError(null)}>{saveError}</Alert>
        </Snackbar>
      )}
    </Box>
  );
}
