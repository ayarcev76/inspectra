import { useState, useEffect, useCallback, useRef } from 'react';
import {
  Paper,
  Typography,
  Box,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Chip,
  IconButton,
  TextField,
  InputAdornment,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  SelectChangeEvent,
  Divider,
  CircularProgress,
  Checkbox,
  FormControlLabel,
} from '@mui/material';
import {
  Search as SearchIcon,
  Add as AddIcon,
  Edit as EditIcon,
  Delete as DeleteIcon,
} from '@mui/icons-material';
import { authStore } from '@/stores/authStore';
import { toastStore } from '@/stores/toastStore';
import { UserRole } from '@/types/common';

const ALL_ROLES: UserRole[] = ['admin', 'inspector', 'coordinator', 'scheduler'];

const roleLabels: Record<UserRole, string> = {
  admin: 'Администратор',
  inspector: 'Инспектор',
  coordinator: 'Координатор',
  scheduler: 'Планировщик',
};

interface User {
  id: string;
  email: string;
  full_name: string;
  manager_email: string | null;
  is_active: boolean;
  created_at: string;
  user_roles: {
    id: string;
    user_id: string;
    enterprise_id: string | null;
    role: UserRole;
    created_at: string;
  }[];
}

export default function UsersPage() {
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [openDialog, setOpenDialog] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [users, setUsers] = useState<User[]>([]);
  const [total, setTotal] = useState(0);

  // Form values
  const [formName, setFormName] = useState('');
  const [formEmail, setFormEmail] = useState('');
  const [formPassword, setFormPassword] = useState('');
  const [formRoles, setFormRoles] = useState<UserRole[]>([]);

  // Ref to track which user we're editing
  const editingUserIdRef = useRef<string | null>(null);

  const fetchUsers = useCallback(async () => {
    setIsLoading(true);
    try {
      const token = authStore.getState().accessToken;
      if (!token) return;

      const response = await fetch('/api/v1/users/?skip=0&limit=100', {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      });

      if (!response.ok) throw new Error('Ошибка загрузки пользователей');

      const data = await response.json();
      setUsers(data.items);
      setTotal(data.total);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки пользователей';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setIsLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchUsers();
  }, [fetchUsers]);

  const refreshList = useCallback(() => {
    fetchUsers();
  }, [fetchUsers]);

  const getUserRoles = (user: User): UserRole[] => {
    return user.user_roles.map(ur => ur.role as UserRole);
  };

  const filtered = users.filter((user) => {
    const matchesSearch =
      user.full_name.toLowerCase().includes(search.toLowerCase()) ||
      user.email.toLowerCase().includes(search.toLowerCase());

    const userRoles = getUserRoles(user);
    const matchesRole = roleFilter === 'all' || userRoles.includes(roleFilter as UserRole);

    return matchesSearch && matchesRole;
  });

  const openEditDialog = (user: User) => {
    setSearch('');
    editingUserIdRef.current = user.id;
    setFormName(user.full_name);
    setFormEmail(user.email);
    setFormPassword('');
    setFormRoles(getUserRoles(user));
    setOpenDialog(true);
  };

  const openAddDialog = () => {
    setSearch('');
    editingUserIdRef.current = null;
    setFormName('');
    setFormEmail('');
    setFormPassword('');
    setFormRoles(['inspector']);
    setOpenDialog(true);
  };

  const closeDialog = () => {
    setOpenDialog(false);
    editingUserIdRef.current = null;
  };

  const handleRoleChange = (e: SelectChangeEvent<UserRole[]>) => {
    setFormRoles(typeof e.target.value === 'string' ? [e.target.value as UserRole] : e.target.value as UserRole[]);
  };

  const handleSave = async () => {
    if (!formName.trim() || !formEmail.trim()) {
      toastStore.getState().addToast({ message: 'Заполните все обязательные поля', type: 'warning' });
      return;
    }

    if (formRoles.length === 0) {
      toastStore.getState().addToast({ message: 'Выберите хотя бы одну роль', type: 'warning' });
      return;
    }

    setIsSubmitting(true);
    try {
      const token = authStore.getState().accessToken;
      if (!token) {
        toastStore.getState().addToast({ message: 'Сессия истекла', type: 'error' });
        setIsSubmitting(false);
        return;
      }

      if (editingUserIdRef.current) {
        // Обновление
        const response = await fetch(`/api/v1/users/${editingUserIdRef.current}`, {
          method: 'PUT',
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            full_name: formName,
            email: formEmail,
            roles: formRoles,
          }),
        });

        if (!response.ok) {
          const text = await response.text();
          let msg = `HTTP ${response.status}`;
          try { msg = JSON.parse(text).error?.message || text; } catch {}
          alert(`Ошибка обновления: ${msg}`);
          setIsSubmitting(false);
          return;
        }
      } else {
        // Создание
        if (!formPassword) {
          toastStore.getState().addToast({ message: 'Введите пароль для нового пользователя', type: 'warning' });
          setIsSubmitting(false);
          return;
        }

        const response = await fetch('/api/v1/users/', {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            full_name: formName,
            email: formEmail,
            password: formPassword,
            roles: formRoles,
          }),
        });

        if (!response.ok) {
          const text = await response.text();
          let msg = `HTTP ${response.status}`;
          try { msg = JSON.parse(text).error?.message || text; } catch {}
          alert(`Ошибка создания: ${msg}`);
          setIsSubmitting(false);
          return;
        }
      }

      toastStore.getState().addToast({
        message: editingUserIdRef.current ? 'Пользователь обновлён' : 'Пользователь создан',
        type: 'success',
      });
      closeDialog();
      refreshList();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка сохранения';
      console.error('handleSave error:', err);
      alert(`Ошибка: ${message}`);
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDelete = async (user: User) => {
    if (!window.confirm(`Удалить пользователя "${user.full_name}"?`)) return;

    try {
      const token = authStore.getState().accessToken;
      if (!token) return;

      const response = await fetch(`/api/v1/users/${user.id}`, {
        method: 'DELETE',
        headers: { 'Authorization': `Bearer ${token}` },
      });

      if (!response.ok) throw new Error('Ошибка при удалении пользователя');

      toastStore.getState().addToast({ message: 'Пользователь удалён', type: 'success' });
      refreshList();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка удаления';
      toastStore.getState().addToast({ message, type: 'error' });
    }
  };

  return (
    <Box>
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Typography variant="h5" sx={{ fontWeight: 600 }}>
          Пользователи
        </Typography>
        <Button
          variant="contained"
          startIcon={<AddIcon />}
          onClick={openAddDialog}
          sx={{ background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)` }}
        >
          Добавить пользователя
        </Button>
      </Box>

      <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
        <Box sx={{ px: 2, py: 2, display: 'flex', gap: 2, flexWrap: 'wrap' }}>
          <TextField
            placeholder="Поиск по имени или email..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            size="small"
            sx={{ flex: 1, minWidth: 250 }}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <SearchIcon color="action" />
                </InputAdornment>
              ),
            }}
          />
          <FormControl size="small" sx={{ minWidth: 160 }}>
            <InputLabel>Роль</InputLabel>
            <Select
              value={roleFilter}
              label="Роль"
              onChange={(e: SelectChangeEvent) => setRoleFilter(e.target.value)}
            >
              <MenuItem value="all">Все роли</MenuItem>
              {ALL_ROLES.map((role) => (
                <MenuItem key={role} value={role}>
                  {roleLabels[role]}
                </MenuItem>
              ))}
            </Select>
          </FormControl>
        </Box>
        <Divider />
        <TableContainer>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Пользователь</TableCell>
                <TableCell>Email</TableCell>
                <TableCell>Роли</TableCell>
                <TableCell>Статус</TableCell>
                <TableCell>Дата создания</TableCell>
                <TableCell align="right">Действия</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {isLoading ? (
                <TableRow>
                  <TableCell colSpan={6} sx={{ textAlign: 'center', py: 4 }}>
                    <CircularProgress />
                  </TableCell>
                </TableRow>
              ) : filtered.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={6} sx={{ textAlign: 'center', py: 4 }}>
                    <Typography variant="body1" color="text.secondary">
                      Пользователи не найдены
                    </Typography>
                  </TableCell>
                </TableRow>
              ) : (
                filtered.map((user) => {
                  const userRoles = getUserRoles(user);
                  return (
                    <TableRow key={user.id} hover>
                      <TableCell>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                          <Box
                            sx={{
                              width: 36,
                              height: 36,
                              borderRadius: '50%',
                              backgroundColor: (theme) => `${theme.palette.primary.main}20`,
                              color: (theme) => theme.palette.primary.main,
                              display: 'flex',
                              alignItems: 'center',
                              justifyContent: 'center',
                              fontWeight: 600,
                              fontSize: '0.875rem',
                            }}
                          >
                            {user.full_name.charAt(0).toUpperCase()}
                          </Box>
                          <Typography variant="body2" sx={{ fontWeight: 500 }}>
                            {user.full_name}
                          </Typography>
                        </Box>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2">{user.email}</Typography>
                        {user.manager_email && (
                          <Typography variant="caption" color="text.secondary">
                            Рук: {user.manager_email}
                          </Typography>
                        )}
                      </TableCell>
                      <TableCell>
                        <Box sx={{ display: 'flex', gap: 0.5, flexWrap: 'wrap' }}>
                          {userRoles.map((role) => (
                            <Chip
                              key={role}
                              label={roleLabels[role]}
                              size="small"
                              variant="outlined"
                              color={
                                role === 'admin' ? 'secondary' :
                                role === 'coordinator' ? 'primary' :
                                role === 'scheduler' ? 'warning' : 'default'
                              }
                            />
                          ))}
                        </Box>
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={user.is_active ? 'Активен' : 'Заблокирован'}
                          size="small"
                          color={user.is_active ? 'success' : 'error'}
                        />
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2" color="text.secondary">
                          {new Date(user.created_at).toLocaleDateString('ru-RU')}
                        </Typography>
                      </TableCell>
                      <TableCell align="right">
                        <IconButton size="small" onClick={() => openEditDialog(user)}>
                          <EditIcon fontSize="small" />
                        </IconButton>
                        <IconButton size="small" color="error" onClick={() => handleDelete(user)}>
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      </TableCell>
                    </TableRow>
                  );
                })
              )}
            </TableBody>
          </Table>
        </TableContainer>
      </Paper>

      <Dialog key={`dialog-${openDialog}`} open={openDialog} onClose={closeDialog} maxWidth="sm" fullWidth>
        <DialogTitle>
          {editingUserIdRef.current ? 'Редактировать пользователя' : 'Добавить пользователя'}
        </DialogTitle>
        <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2, pt: 3 }}>
          <TextField
            fullWidth
            id="dialog-name"
            label="ФИО"
            value={formName}
            onChange={(e) => setFormName(e.target.value)}
          />
          <TextField
            fullWidth
            id="dialog-email"
            label="Email"
            type="email"
            value={formEmail}
            onChange={(e) => setFormEmail(e.target.value)}
          />
          {!editingUserIdRef.current && (
            <TextField
              fullWidth
              label="Пароль"
              type="password"
              value={formPassword}
              onChange={(e) => setFormPassword(e.target.value)}
              helperText="Минимум 6 символов"
            />
          )}
          <FormControl fullWidth>
            <InputLabel id="roles-multiple-label">Роли</InputLabel>
            <Select
              labelId="roles-multiple-label"
              multiple
              value={formRoles}
              onChange={handleRoleChange}
              label="Роли"
              renderValue={(selected) => (
                <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5 }}>
                  {((selected as UserRole[]).map((role) => (
                    <Chip key={role} label={roleLabels[role]} size="small" />
                  )))}
                </Box>
              )}
            >
              {ALL_ROLES.map((role) => (
                <MenuItem key={role} value={role}>
                  <Checkbox checked={formRoles.indexOf(role) > -1} />
                  {roleLabels[role]}
                </MenuItem>
              ))}
            </Select>
          </FormControl>
        </DialogContent>
        <DialogActions>
          <Button onClick={closeDialog}>Отмена</Button>
          <Button
            variant="contained"
            onClick={handleSave}
            disabled={isSubmitting}
            sx={{ background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)` }}
          >
            {isSubmitting ? 'Сохранение...' : editingUserIdRef.current ? 'Сохранить' : 'Добавить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
