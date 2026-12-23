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
  Tabs,
  Tab,
  Grid,
  Card,
  CardContent,
  Alert,
  alpha,
  useTheme,
} from '@mui/material';
import {
  Search as SearchIcon,
  Add as AddIcon,
  Edit as EditIcon,
  Delete as DeleteIcon,
  CheckCircle as CheckCircleIcon,
  Cancel as CancelIcon,
  Visibility as VisibilityIcon,
  Pending as PendingIcon,
  ManageAccounts as ManageAccountsIcon,
} from '@mui/icons-material';
import { toastStore } from '@/stores/toastStore';
import { UserRole, UserRoleEntry } from '@/types/common';
import type { User } from '@/types/user';
import {
  getRegistrationRequests,
  approveRegistrationRequest,
  rejectRegistrationRequest,
  deleteRegistrationRequest,
  type RegistrationRequest,
} from '@/api/registration';
import { getUsers, createUser, updateUser, deleteUser } from '@/api/users';
import { getOrganizationsTree } from '@/api/organizations';
import { getContractors } from '@/api/contractors';
import type { OrganizationTreeItem, DepartmentTreeItem } from '@/types/organization';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';
import PageHeader from '@/components/PageHeader';

const ALL_ROLES: UserRole[] = ['admin', 'inspector', 'manager', 'contractor'];

const roleLabels: Record<UserRole, string> = {
  admin: 'Администратор',
  inspector: 'Инспектор',
  manager: 'Руководитель',
  contractor: 'Подрядчик',
};

const requestStatusLabels: Record<string, string> = {
  pending: 'Ожидает',
  approved: 'Одобрена',
  rejected: 'Отклонена',
};

const requestStatusColors: Record<string, 'warning' | 'success' | 'error' | 'default'> = {
  pending: 'warning',
  approved: 'success',
  rejected: 'error',
};


interface RoleScopeForm {
  scope_level: string;
  organization_id: string | null;
  enterprise_id: string | null;
  department_id: string | null;
  contractor_organization_id: string | null;
}

function defaultScopeForRole(role: UserRole): RoleScopeForm {
  return {
    scope_level:
      role === 'admin' ? 'admin' : role === 'contractor' ? 'organization' : 'department',
    organization_id: null,
    enterprise_id: null,
    department_id: null,
    contractor_organization_id: null,
  };
}

function formatLastLogin(value?: string | null): string {
  if (!value) return '—';
  return new Date(value).toLocaleString('ru-RU', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function flattenDepartments(depts: DepartmentTreeItem[]): DepartmentTreeItem[] {
  const out: DepartmentTreeItem[] = [];
  for (const d of depts) {
    out.push(d);
    if (d.children?.length) out.push(...flattenDepartments(d.children));
  }
  return out;
}

interface TabPanelProps {
  children?: React.ReactNode;
  index: number;
  value: number;
}

function TabPanel(props: TabPanelProps) {
  const { children, value, index, ...other } = props;
  return (
    <div role="tabpanel" hidden={value !== index} style={{ ...other }}>
      {value === index && <Box sx={{ px: 3, pt: 2, pb: 3 }}>{children}</Box>}
    </div>
  );
}

export default function UsersPage() {
  const theme = useTheme();
  const [tabValue, setTabValue] = useState(0);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [openDialog, setOpenDialog] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [users, setUsers] = useState<User[]>([]);

  // Заявки
  const [requests, setRequests] = useState<RegistrationRequest[]>([]);
  const [requestTotal, setRequestTotal] = useState(0);
  const [requestSearch, setRequestSearch] = useState('');
  const [requestStatusFilter, setRequestStatusFilter] = useState('all');
  const [selectedRequest, setSelectedRequest] = useState<RegistrationRequest | null>(null);
  const [openViewDialog, setOpenViewDialog] = useState(false);
  const [openRejectDialog, setOpenRejectDialog] = useState(false);
  const [rejectReason, setRejectReason] = useState('');
  const [approveSuccess, setApproveSuccess] = useState(false);

  // Form values
  const [formName, setFormName] = useState('');
  const [formEmail, setFormEmail] = useState('');
  const [formPassword, setFormPassword] = useState('');
  const [formRoles, setFormRoles] = useState<string[]>([]);
  const [formRoleScopes, setFormRoleScopes] = useState<Record<string, RoleScopeForm>>({});
  const [orgTree, setOrgTree] = useState<OrganizationTreeItem[]>([]);
  const [contractors, setContractors] = useState<{ id: string; name: string }[]>([]);

  const editingUserIdRef = useRef<string | null>(null);

  // Загрузка пользователей
  const fetchUsers = useCallback(async () => {
    setIsLoading(true);
    try {
      const data = await getUsers({ skip: 0, limit: 100 });
      setUsers(data.items);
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

  // Загрузка дерева организаций для выбора областей видимости
  const fetchOrgTree = useCallback(async () => {
    try {
      const data = await getOrganizationsTree();
      setOrgTree(data || []);
    } catch {
      setOrgTree([]);
    }
  }, []);

  useEffect(() => {
    fetchOrgTree();
  }, [fetchOrgTree]);

  const fetchContractors = useCallback(async () => {
    try {
      const data = await getContractors(false);
      setContractors(data.map((c) => ({ id: c.id, name: c.name })));
    } catch {
      setContractors([]);
    }
  }, []);

  useEffect(() => {
    fetchContractors();
  }, [fetchContractors]);

  // Загрузка заявок
  const fetchRequests = useCallback(async () => {
    try {
      const response = await getRegistrationRequests(requestStatusFilter === 'all' ? undefined : requestStatusFilter);
      setRequests(response.items);
      setRequestTotal(response.total);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки заявок';
      toastStore.getState().addToast({ message, type: 'error' });
    }
  }, [requestStatusFilter]);

  useEffect(() => {
    fetchRequests();
  }, [fetchRequests]);

  useRefreshOnFocus(() => {
    void fetchUsers();
    void fetchRequests();
    void fetchOrgTree();
  });

  // Tab change
  const handleTabChange = useCallback((_: React.ChangeEvent<{}>, newValue: number) => {
    setTabValue(newValue);
  }, []);

  const refreshList = useCallback(() => { fetchUsers(); }, [fetchUsers]);

  const getUserRoles = (user: User): UserRole[] => user.user_roles.map((ur) => ur.role);

  const getUserRoleScopes = (user: User): Record<string, RoleScopeForm> => {
    const scopes: Record<string, RoleScopeForm> = {};
    for (const ur of user.user_roles) {
      scopes[ur.role] = {
        scope_level: ur.scope_level,
        enterprise_id: ur.enterprise_id,
        organization_id: ur.organization_id,
        department_id: ur.department_id ?? null,
        contractor_organization_id: ur.contractor_organization_id ?? null,
      };
    }
    return scopes;
  };

  const findOrgName = (id: string | null) => orgTree.find((o) => o.id === id)?.name ?? '—';
  const findEntName = (id: string | null) => {
    for (const o of orgTree) {
      const e = o.enterprises.find((x) => x.id === id);
      if (e) return e.name;
    }
    return '—';
  };
  const findDeptName = (id: string | null) => {
    for (const o of orgTree) {
      for (const e of o.enterprises) {
        const d = flattenDepartments(e.departments).find((x) => x.id === id);
        if (d) return d.name;
      }
    }
    return '—';
  };
  const findContractorName = (id: string | null) =>
    contractors.find((c) => c.id === id)?.name ?? '—';
  const describeScope = (ur: UserRoleEntry): string => {
    if (ur.role === 'admin') return 'Всё';
    if (ur.role === 'contractor') {
      return `Подрядчик: ${findContractorName(ur.contractor_organization_id ?? null)}`;
    }
    switch (ur.scope_level) {
      case 'admin': return 'Всё';
      case 'organization': return `Орг.: ${findOrgName(ur.organization_id)}`;
      case 'enterprise': return `Предпр.: ${findEntName(ur.enterprise_id)}`;
      case 'department': return `Подразд.: ${findDeptName(ur.department_id)}`;
      default: return ur.scope_level;
    }
  };

  const filtered = users.filter((user) => {
    const matchesSearch = user.full_name.toLowerCase().includes(search.toLowerCase()) || user.email.toLowerCase().includes(search.toLowerCase());
    const userRoles = getUserRoles(user);
    const matchesRole = roleFilter === 'all' || userRoles.includes(roleFilter as UserRole);
    return matchesSearch && matchesRole;
  });

  // Заявки: фильтрация
  const filteredRequests = requests.filter((req) =>
    req.full_name.toLowerCase().includes(requestSearch.toLowerCase()) ||
    req.email.toLowerCase().includes(requestSearch.toLowerCase())
  );

  // Диалоги пользователей
  const openEditDialog = (user: User) => {
    setSearch('');
    editingUserIdRef.current = user.id;
    setFormName(user.full_name);
    setFormEmail(user.email);
    setFormPassword('');
    const roles = getUserRoles(user);
    setFormRoles(roles);
    setFormRoleScopes(getUserRoleScopes(user));
    setOpenDialog(true);
  };

  const openAddDialog = () => {
    setSearch('');
    editingUserIdRef.current = null;
    setFormName('');
    setFormEmail('');
    setFormPassword('');
    setFormRoles(['inspector']);
    setFormRoleScopes({ inspector: defaultScopeForRole('inspector') });
    setOpenDialog(true);
  };

  const closeDialog = () => {
    setOpenDialog(false);
    editingUserIdRef.current = null;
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
    // Проверяем привязку к области видимости в зависимости от роли.
    for (const role of formRoles) {
      const scope = formRoleScopes[role];
      if (!scope || role === 'admin') continue;
      if (role === 'contractor') {
        if (!scope.contractor_organization_id) {
          toastStore.getState().addToast({ message: 'Выберите подрядную организацию для роли «Подрядчик»', type: 'warning' });
          return;
        }
        continue;
      }
      const needsOrg = scope.scope_level === 'organization' || scope.scope_level === 'enterprise' || scope.scope_level === 'department';
      const needsEnt = scope.scope_level === 'enterprise' || scope.scope_level === 'department';
      const needsDept = scope.scope_level === 'department';
      if (needsOrg && !scope.organization_id) {
        toastStore.getState().addToast({ message: `Выберите организацию для роли «${roleLabels[role as UserRole]}»`, type: 'warning' });
        return;
      }
      if (needsEnt && !scope.enterprise_id) {
        toastStore.getState().addToast({ message: `Выберите предприятие для роли «${roleLabels[role as UserRole]}»`, type: 'warning' });
        return;
      }
      if (needsDept && !scope.department_id) {
        toastStore.getState().addToast({ message: `Выберите подразделение для роли «${roleLabels[role as UserRole]}»`, type: 'warning' });
        return;
      }
    }
    setIsSubmitting(true);
    try {
      // Формируем роли в новом формате
      const rolesPayload = formRoles.map((role) => {
        const scope = formRoleScopes[role] || defaultScopeForRole(role as UserRole);
        if (role === 'admin') {
          return {
            role,
            scope_level: 'admin',
            organization_id: null,
            enterprise_id: null,
            department_id: null,
            contractor_organization_id: null,
          };
        }
        if (role === 'contractor') {
          return {
            role,
            scope_level: 'organization',
            organization_id: null,
            enterprise_id: null,
            department_id: null,
            contractor_organization_id: scope.contractor_organization_id,
          };
        }
        return {
          role,
          scope_level: scope.scope_level,
          organization_id: scope.organization_id,
          enterprise_id: scope.enterprise_id,
          department_id: scope.department_id,
          contractor_organization_id: null,
        };
      });

      if (editingUserIdRef.current) {
        await updateUser(editingUserIdRef.current, {
          full_name: formName,
          email: formEmail,
          roles: rolesPayload,
        });
        toastStore.getState().addToast({
          message: 'Пользователь обновлён',
          type: 'success',
        });
        } else {
          if (!formPassword) {
            toastStore.getState().addToast({ message: 'Введите пароль для нового пользователя', type: 'warning' });
            setIsSubmitting(false);
            return;
          }
          await createUser({
            full_name: formName,
            email: formEmail,
            password: formPassword,
            roles: rolesPayload,
          });
        toastStore.getState().addToast({
          message: 'Пользователь создан',
          type: 'success',
        });
      }
      closeDialog();
      refreshList();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка сохранения';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDelete = async (user: User) => {
    if (!window.confirm(`Удалить пользователя "${user.full_name}"?`)) return;
    try {
      await deleteUser(user.id);
      toastStore.getState().addToast({ message: 'Пользователь удалён', type: 'success' });
      refreshList();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка удаления';
      toastStore.getState().addToast({ message, type: 'error' });
    }
  };

  // Заявки: действия
  const handleOpenView = (request: RegistrationRequest) => {
    setSelectedRequest(request);
    setOpenViewDialog(true);
  };

  const handleApprove = async () => {
    if (!selectedRequest) return;
    setIsSubmitting(true);
    try {
      const result = await approveRegistrationRequest(selectedRequest.id);
      toastStore.getState().addToast({
        message: `Заявка одобрена. Пользователь "${result.user.full_name}" автоматически авторизован.`,
        type: 'success',
      });
      setApproveSuccess(true);
      setTimeout(() => {
        setApproveSuccess(false);
        setOpenViewDialog(false);
        fetchRequests();
      }, 2000);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка при одобрении заявки';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleReject = async () => {
    if (!selectedRequest) return;
    setIsSubmitting(true);
    try {
      await rejectRegistrationRequest(selectedRequest.id, { reason: rejectReason });
      toastStore.getState().addToast({ message: 'Заявка отклонена', type: 'success' });
      fetchRequests();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка при отклонении заявки';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setIsSubmitting(false);
      setOpenRejectDialog(false);
      setSelectedRequest(null);
      setRejectReason('');
    }
  };

  const handleDeleteRequest = async () => {
    if (!selectedRequest) return;
    try {
      await deleteRegistrationRequest(selectedRequest.id);
      toastStore.getState().addToast({ message: 'Заявка удалена', type: 'success' });
      fetchRequests();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка при удалении заявки';
      toastStore.getState().addToast({ message, type: 'error' });
    }
    setSelectedRequest(null);
  };

  const pendingCount = requests.filter((r) => r.status === 'pending').length;

  return (
    <Box>
      <PageHeader
        icon={<ManageAccountsIcon sx={{ fontSize: 32 }} />}
        title="Управление пользователями"
        subtitle="Пользователи системы и заявки на регистрацию."
      />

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
                minHeight: 52,
                fontSize: '0.9rem',
                fontWeight: 500,
                textTransform: 'none',
                fontFamily: "'Manrope', sans-serif",
              },
            }}
          >
            <Tab
              label={
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Typography>Пользователи</Typography>
                  <Chip label={users.length} size="small" variant="outlined" sx={{ fontSize: '0.7rem', height: 20 }} />
                </Box>
              }
              id="users-tab"
            />
            <Tab
              label={
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Typography>Заявки на регистрацию</Typography>
                  {pendingCount > 0 && (
                    <Chip
                      label={pendingCount}
                      size="small"
                      color="warning"
                      sx={{ fontSize: '0.7rem', height: 20 }}
                    />
                  )}
                </Box>
              }
              id="requests-tab"
            />
          </Tabs>
        </Box>

        {/* Вкладка: Пользователи */}
        <TabPanel value={tabValue} index={0}>
          <Box sx={{ mb: 2 }}>
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 2 }}>
              <Typography variant="subtitle2" sx={{ fontWeight: 600, color: 'text.secondary', textTransform: 'uppercase', letterSpacing: '0.05em', fontSize: '0.7rem' }}>
                Список пользователей системы
              </Typography>
              <Button
                variant="contained"
                startIcon={<AddIcon />}
                onClick={openAddDialog}
                sx={{
                  background: `linear-gradient(135deg, ${theme.palette.primary.main} 0%, ${theme.palette.primary.dark} 100%)`,
                  fontSize: '0.85rem',
                }}
              >
                Добавить пользователя
              </Button>
            </Box>

            <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)', border: `1px solid ${theme.palette.divider}` }}>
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
                  <Select value={roleFilter} label="Роль" onChange={(e: SelectChangeEvent) => setRoleFilter(e.target.value)}>
                    <MenuItem value="all">Все роли</MenuItem>
                    {ALL_ROLES.map((role) => (
                      <MenuItem key={role} value={role}>{roleLabels[role]}</MenuItem>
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
                      <TableCell>Область видимости</TableCell>
                      <TableCell>Статус</TableCell>
                      <TableCell>Дата создания</TableCell>
                      <TableCell>Последний вход</TableCell>
                      <TableCell align="right">Действия</TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {isLoading ? (
                      <TableRow>
                        <TableCell colSpan={8} sx={{ textAlign: 'center', py: 4 }}>
                          <CircularProgress />
                        </TableCell>
                      </TableRow>
                    ) : filtered.length === 0 ? (
                      <TableRow>
                        <TableCell colSpan={8} sx={{ textAlign: 'center', py: 4 }}>
                          <Typography variant="body1" color="text.secondary">Пользователи не найдены</Typography>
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
                                    backgroundColor: alpha(theme.palette.primary.main, 0.1),
                                    color: theme.palette.primary.main,
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    fontWeight: 600,
                                    fontSize: '0.875rem',
                                  }}
                                >
                                  {user.full_name.charAt(0).toUpperCase()}
                                </Box>
                                <Typography variant="body2" sx={{ fontWeight: 500 }}>{user.full_name}</Typography>
                              </Box>
                            </TableCell>
                            <TableCell>
                              <Typography variant="body2">{user.email}</Typography>
                              {user.manager_email && (
                                <Typography variant="caption" color="text.secondary">Рук: {user.manager_email}</Typography>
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
                                    color={role === 'admin' ? 'secondary' : role === 'manager' ? 'primary' : role === 'contractor' ? 'warning' : 'default'}
                                  />
                                ))}
                              </Box>
                            </TableCell>
                            <TableCell>
                              <Box sx={{ display: 'flex', flexDirection: 'column', gap: 0.25 }}>
                                {user.user_roles.map((ur) => (
                                  <Typography key={ur.id} variant="caption" color="text.secondary">
                                    {describeScope(ur)}
                                  </Typography>
                                ))}
                              </Box>
                            </TableCell>
                            <TableCell>
                              <Chip label={user.is_active ? 'Активен' : 'Заблокирован'} size="small" color={user.is_active ? 'success' : 'error'} />
                            </TableCell>
                            <TableCell>
                              <Typography variant="body2" color="text.secondary">
                                {new Date(user.created_at).toLocaleDateString('ru-RU')}
                              </Typography>
                            </TableCell>
                            <TableCell>
                              <Typography variant="body2" color="text.secondary">
                                {formatLastLogin(user.last_login)}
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
          </Box>

          {/* Диалог пользователя */}
          <Dialog key={`dialog-${openDialog}`} open={openDialog} onClose={closeDialog} maxWidth="sm" fullWidth>
            <DialogTitle>{editingUserIdRef.current ? 'Редактировать пользователя' : 'Добавить пользователя'}</DialogTitle>
            <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
              <TextField fullWidth id="dialog-name" label="ФИО" value={formName} onChange={(e) => setFormName(e.target.value)} />
              <TextField fullWidth id="dialog-email" label="Email" type="email" value={formEmail} onChange={(e) => setFormEmail(e.target.value)} />
              {!editingUserIdRef.current && (
                <TextField fullWidth label="Пароль" type="password" value={formPassword} onChange={(e) => setFormPassword(e.target.value)} helperText="Минимум 6 символов" />
              )}
              <FormControl fullWidth>
                <InputLabel id="roles-multiple-label">Роли</InputLabel>
                <Select
                  labelId="roles-multiple-label"
                  multiple
                  value={formRoles}
                  onChange={(e) => {
                    const roles = typeof e.target.value === 'string' ? [e.target.value as UserRole] : e.target.value as UserRole[];
                    setFormRoles(roles);
                    // Инициализируем scope для новых ролей
                    const newScopes = { ...formRoleScopes };
                    for (const role of roles) {
                      if (!newScopes[role]) {
                        newScopes[role] = defaultScopeForRole(role);
                      }
                    }
                    setFormRoleScopes(newScopes);
                  }}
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

              {/* Область видимости (scope) для каждой выбранной роли */}
              {formRoles.map((role) => {
                const scope = formRoleScopes[role] || defaultScopeForRole(role as UserRole);
                const selectedOrg = orgTree.find((o) => o.id === scope.organization_id);
                const enterpriseOptions = selectedOrg?.enterprises ?? [];
                const selectedEnt = enterpriseOptions.find((e) => e.id === scope.enterprise_id);
                const departmentOptions = selectedEnt ? flattenDepartments(selectedEnt.departments) : [];

                const isAdminRole = role === 'admin';
                const isContractorRole = role === 'contractor';
                const needsOrg = !isAdminRole && !isContractorRole && (scope.scope_level === 'organization' || scope.scope_level === 'enterprise' || scope.scope_level === 'department');
                const needsEnt = !isAdminRole && !isContractorRole && (scope.scope_level === 'enterprise' || scope.scope_level === 'department');
                const needsDept = !isAdminRole && !isContractorRole && scope.scope_level === 'department';

                const updateScope = (patch: Partial<RoleScopeForm>) => {
                  setFormRoleScopes((prev) => ({ ...prev, [role]: { ...scope, ...patch } }));
                };

                return (
                  <Box
                    key={`scope-${role}`}
                    sx={{ mt: 1, p: 1.5, border: `1px solid ${theme.palette.divider}`, borderRadius: 1.5 }}
                  >
                    <Typography variant="body2" sx={{ fontWeight: 600, mb: 1 }}>
                      Область видимости: {roleLabels[role as UserRole]}
                    </Typography>
                    {isAdminRole ? (
                      <Typography variant="body2" color="text.secondary">
                        Полный доступ ко всем данным системы.
                      </Typography>
                    ) : isContractorRole ? (
                      <FormControl fullWidth size="small">
                        <InputLabel>Подрядная организация</InputLabel>
                        <Select
                          value={scope.contractor_organization_id || ''}
                          label="Подрядная организация"
                          onChange={(e) => updateScope({ contractor_organization_id: e.target.value || null })}
                        >
                          {contractors.map((c) => (
                            <MenuItem key={c.id} value={c.id}>{c.name}</MenuItem>
                          ))}
                        </Select>
                      </FormControl>
                    ) : (
                      <Grid container spacing={2}>
                        <Grid item xs={12} sm={needsDept ? 3 : needsEnt ? 4 : 6}>
                          <FormControl fullWidth size="small">
                            <InputLabel>Уровень</InputLabel>
                            <Select
                              value={scope.scope_level}
                              label="Уровень"
                              onChange={(e) =>
                                updateScope({ scope_level: e.target.value, organization_id: null, enterprise_id: null, department_id: null })
                              }
                            >
                              <MenuItem value="organization">Организация</MenuItem>
                              <MenuItem value="enterprise">Предприятие</MenuItem>
                              <MenuItem value="department">Подразделение</MenuItem>
                            </Select>
                          </FormControl>
                        </Grid>
                        {needsOrg && (
                          <Grid item xs={12} sm={needsDept ? 3 : needsEnt ? 4 : 6}>
                            <FormControl fullWidth size="small">
                              <InputLabel>Организация</InputLabel>
                              <Select
                                value={scope.organization_id || ''}
                                label="Организация"
                                onChange={(e) =>
                                  updateScope({ organization_id: e.target.value || null, enterprise_id: null, department_id: null })
                                }
                              >
                                {orgTree.map((o) => (
                                  <MenuItem key={o.id} value={o.id}>{o.name}</MenuItem>
                                ))}
                              </Select>
                            </FormControl>
                          </Grid>
                        )}
                        {needsEnt && (
                          <Grid item xs={12} sm={needsDept ? 3 : 4}>
                            <FormControl fullWidth size="small" disabled={!scope.organization_id}>
                              <InputLabel>Предприятие</InputLabel>
                              <Select
                                value={scope.enterprise_id || ''}
                                label="Предприятие"
                                onChange={(e) => updateScope({ enterprise_id: e.target.value || null, department_id: null })}
                              >
                                {enterpriseOptions.map((e) => (
                                  <MenuItem key={e.id} value={e.id}>{e.name}</MenuItem>
                                ))}
                              </Select>
                            </FormControl>
                          </Grid>
                        )}
                        {needsDept && (
                          <Grid item xs={12} sm={3}>
                            <FormControl fullWidth size="small" disabled={!scope.enterprise_id}>
                              <InputLabel>Подразделение</InputLabel>
                              <Select
                                value={scope.department_id || ''}
                                label="Подразделение"
                                onChange={(e) => updateScope({ department_id: e.target.value || null })}
                              >
                                {departmentOptions.map((d) => (
                                  <MenuItem key={d.id} value={d.id}>{d.name}</MenuItem>
                                ))}
                              </Select>
                            </FormControl>
                          </Grid>
                        )}
                      </Grid>
                    )}
                  </Box>
                );
              })}
            </DialogContent>
            <DialogActions>
              <Button onClick={closeDialog}>Отмена</Button>
              <Button variant="contained" onClick={handleSave} disabled={isSubmitting} sx={{ background: `linear-gradient(135deg, ${theme.palette.primary.main} 0%, ${theme.palette.primary.dark} 100%)` }}>
                {isSubmitting ? 'Сохранение...' : editingUserIdRef.current ? 'Сохранить' : 'Добавить'}
              </Button>
            </DialogActions>
          </Dialog>
        </TabPanel>

        {/* Вкладка: Заявки */}
        <TabPanel value={tabValue} index={1}>
          {/* Статистика */}
          <Grid container spacing={2} sx={{ mb: 3 }}>
            <Grid item xs={12} sm={4}>
              <Card elevation={0} sx={{ border: `1px solid ${theme.palette.divider}`, borderRadius: 2, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                    <PendingIcon color="warning" />
                    <Typography variant="h5" sx={{ fontWeight: 700 }}>{requestTotal}</Typography>
                  </Box>
                  <Typography variant="body2" color="text.secondary">Всего заявок</Typography>
                </CardContent>
              </Card>
            </Grid>
            <Grid item xs={12} sm={4}>
              <Card elevation={0} sx={{ border: `1px solid ${theme.palette.divider}`, borderRadius: 2, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                    <Chip label="Ожидает" size="small" color="warning" sx={{ textTransform: 'capitalize' }} />
                  </Box>
                  <Typography variant="h5" sx={{ fontWeight: 700 }}>{pendingCount}</Typography>
                  <Typography variant="body2" color="text.secondary">Ожидают рассмотрения</Typography>
                </CardContent>
              </Card>
            </Grid>
            <Grid item xs={12} sm={4}>
              <Card elevation={0} sx={{ border: `1px solid ${theme.palette.divider}`, borderRadius: 2, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                    <Chip label="Одобрена" size="small" color="success" sx={{ textTransform: 'capitalize' }} />
                  </Box>
                  <Typography variant="h5" sx={{ fontWeight: 700 }}>
                    {requests.filter((r) => r.status === 'approved').length}
                  </Typography>
                  <Typography variant="body2" color="text.secondary">Одобрено</Typography>
                </CardContent>
              </Card>
            </Grid>
          </Grid>

          <Box sx={{ mb: 2 }}>
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 2 }}>
              <Typography variant="subtitle2" sx={{ fontWeight: 600, color: 'text.secondary', textTransform: 'uppercase', letterSpacing: '0.05em', fontSize: '0.7rem' }}>
                Заявки на регистрацию
              </Typography>
            </Box>

            <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)', border: `1px solid ${theme.palette.divider}` }}>
              <Box sx={{ px: 2, py: 2, display: 'flex', gap: 2, flexWrap: 'wrap' }}>
                <TextField
                  placeholder="Поиск по имени или email..."
                  value={requestSearch}
                  onChange={(e) => setRequestSearch(e.target.value)}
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
                  <InputLabel>Статус</InputLabel>
                  <Select value={requestStatusFilter} label="Статус" onChange={(e: SelectChangeEvent) => setRequestStatusFilter(e.target.value)}>
                    <MenuItem value="all">Все статусы</MenuItem>
                    <MenuItem value="pending">Ожидает</MenuItem>
                    <MenuItem value="approved">Одобрена</MenuItem>
                    <MenuItem value="rejected">Отклонена</MenuItem>
                  </Select>
                </FormControl>
              </Box>
              <Divider />
              <TableContainer>
                <Table>
                  <TableHead>
                    <TableRow>
                      <TableCell>ФИО</TableCell>
                      <TableCell>Email</TableCell>
                      <TableCell>Руководитель</TableCell>
                      <TableCell>Статус</TableCell>
                      <TableCell>Дата создания</TableCell>
                      <TableCell align="right">Действия</TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {filteredRequests.length === 0 ? (
                      <TableRow>
                        <TableCell colSpan={6} sx={{ textAlign: 'center', py: 4 }}>
                          <Typography variant="body1" color="text.secondary">Заявки не найдены</Typography>
                        </TableCell>
                      </TableRow>
                    ) : (
                      filteredRequests.map((request) => (
                        <TableRow key={request.id} hover>
                          <TableCell>
                            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                              <Box
                                sx={{
                                  width: 36, height: 36, borderRadius: '50%',
                                  backgroundColor: alpha(theme.palette.primary.main, 0.1),
                                  color: theme.palette.primary.main,
                                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                                  fontWeight: 600, fontSize: '0.875rem',
                                }}
                              >
                                {request.full_name.charAt(0).toUpperCase()}
                              </Box>
                              <Typography variant="body2" sx={{ fontWeight: 500 }}>{request.full_name}</Typography>
                            </Box>
                          </TableCell>
                          <TableCell><Typography variant="body2">{request.email}</Typography></TableCell>
                          <TableCell><Typography variant="body2" color="text.secondary">{request.manager_email || '—'}</Typography></TableCell>
                          <TableCell>
                            <Chip label={requestStatusLabels[request.status]} size="small" color={requestStatusColors[request.status]} sx={{ textTransform: 'capitalize' }} />
                          </TableCell>
                          <TableCell>
                            <Typography variant="body2" color="text.secondary">
                              {request.created_at ? new Date(request.created_at).toLocaleDateString('ru-RU') : '—'}
                            </Typography>
                          </TableCell>
                          <TableCell align="right">
                            <IconButton size="small" onClick={() => handleOpenView(request)}>
                              <VisibilityIcon fontSize="small" />
                            </IconButton>
                            {request.status === 'pending' && (
                              <>
                                <IconButton size="small" color="success" onClick={() => handleOpenView(request)} sx={{ mr: 0.5 }}>
                                  <CheckCircleIcon fontSize="small" />
                                </IconButton>
                                <IconButton size="small" color="error" onClick={() => {
                                  setSelectedRequest(request);
                                  setOpenRejectDialog(true);
                                }}>
                                  <CancelIcon fontSize="small" />
                                </IconButton>
                              </>
                            )}
                            {request.status !== 'pending' && (
                              <IconButton size="small" color="error" onClick={() => { setSelectedRequest(request); handleDeleteRequest(); }}>
                                <DeleteIcon fontSize="small" />
                              </IconButton>
                            )}
                          </TableCell>
                        </TableRow>
                      ))
                    )}
                  </TableBody>
                </Table>
              </TableContainer>
            </Paper>
          </Box>

          {/* Диалог просмотра заявки */}
          <Dialog open={openViewDialog} onClose={() => { setOpenViewDialog(false); setSelectedRequest(null); }} maxWidth="sm" fullWidth>
            <DialogTitle>Детали заявки</DialogTitle>
            <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
              {selectedRequest && (
                <>
                  <TextField fullWidth label="ФИО" value={selectedRequest.full_name} InputProps={{ readOnly: true }} />
                  <TextField fullWidth label="Email" value={selectedRequest.email} InputProps={{ readOnly: true }} />
                  <TextField fullWidth label="Email руководителя" value={selectedRequest.manager_email || '—'} InputProps={{ readOnly: true }} />
                  <TextField fullWidth label="Статус" value={requestStatusLabels[selectedRequest.status]} InputProps={{ readOnly: true }} />
                  {selectedRequest.rejected_reason && (
                    <Alert severity="error">Причина отклонения: {selectedRequest.rejected_reason}</Alert>
                  )}
                  <Typography variant="caption" color="text.secondary">
                    Создана: {selectedRequest.created_at ? new Date(selectedRequest.created_at).toLocaleString('ru-RU') : '—'}
                  </Typography>
                </>
              )}
            </DialogContent>
            <DialogActions>
              <Button onClick={() => { setOpenViewDialog(false); setSelectedRequest(null); }}>Закрыть</Button>
              {selectedRequest?.status === 'pending' && (
                <>
                  <Button
                    variant="outlined"
                    color="error"
                    onClick={() => {
                      setOpenViewDialog(false);
                      setOpenRejectDialog(true);
                    }}
                    startIcon={<CancelIcon />}
                  >
                    Отклонить
                  </Button>
                  <Button variant="contained" color="success" onClick={handleApprove} disabled={isSubmitting} startIcon={isSubmitting ? undefined : <CheckCircleIcon />}>
                    {isSubmitting ? 'Одобрение...' : 'Одобрить'}
                  </Button>
                </>
              )}
            </DialogActions>
          </Dialog>

          {/* Диалог отклонения */}
          <Dialog open={openRejectDialog} onClose={() => { setOpenRejectDialog(false); setSelectedRequest(null); setRejectReason(''); }} maxWidth="sm" fullWidth>
            <DialogTitle>Отклонить заявку</DialogTitle>
            <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
              <Typography variant="body2">
                Заявка: <strong>{selectedRequest?.full_name}</strong> ({selectedRequest?.email})
              </Typography>
              <TextField
                fullWidth
                label="Причина отклонения (необязательно)"
                multiline
                rows={3}
                value={rejectReason}
                onChange={(e) => setRejectReason(e.target.value)}
                placeholder="Укажите причину, по которой заявка была отклонена..."
              />
            </DialogContent>
            <DialogActions>
              <Button onClick={() => { setOpenRejectDialog(false); setSelectedRequest(null); setRejectReason(''); }}>Отмена</Button>
              <Button variant="contained" color="error" onClick={handleReject} disabled={isSubmitting} startIcon={isSubmitting ? undefined : <CancelIcon />}>
                {isSubmitting ? 'Отклонение...' : 'Отклонить заявку'}
              </Button>
            </DialogActions>
          </Dialog>

          {/* Диалог успешного одобрения */}
          <Dialog open={approveSuccess} onClose={() => setApproveSuccess(false)} maxWidth="sm" fullWidth>
            <DialogContent sx={{ textAlign: 'center', py: 4 }}>
              <CheckCircleIcon sx={{ fontSize: 64, color: 'success.main', mb: 2 }} />
              <Typography variant="h6" sx={{ mb: 1 }}>Заявка одобрена!</Typography>
              <Typography variant="body2" color="text.secondary">Выполняется автоматическая авторизация...</Typography>
            </DialogContent>
          </Dialog>
        </TabPanel>
      </Paper>
    </Box>
  );
}
