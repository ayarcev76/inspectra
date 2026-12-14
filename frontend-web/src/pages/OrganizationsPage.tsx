import { useState, useEffect, useCallback } from 'react';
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
  Grid,
  Divider,
  List,
  ListItem,
  ListItemButton,
  ListItemText,
  ListItemIcon,
  IconButton,
  CircularProgress,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  Stack,
  Menu,
  MenuItem,
} from '@mui/material';
import {
  Business,
  Add,
  Edit,
  Delete,
  CorporateFare,
  MoreVert,
  ExpandMore,
  ChevronRight,
} from '@mui/icons-material';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { authStore } from '@/stores/authStore';
import { getApiErrorMessage } from '@/api/client';
import {
  getOrganizationsTree,
  createOrganization,
  updateOrganization,
  deleteOrganization,
  createEnterprise,
  updateEnterprise,
  deleteEnterprise,
  createDepartment,
  updateDepartment,
  deleteDepartment,
} from '@/api/organizations';
import type { Organization, OrganizationCreate, OrganizationUpdate } from '@/types/organization';
import type { EnterpriseItem, DepartmentItem } from '@/api/organizations';

// ── Dialog для создания/редактирования организации ──────────────────

function OrganizationDialog({
  open,
  onClose,
  onCreate,
  onUpdate,
  initialData,
}: {
  open: boolean;
  onClose: () => void;
  onCreate: (data: OrganizationCreate) => void;
  onUpdate: (data: OrganizationUpdate) => void;
  initialData?: Organization | null;
}) {
  const [name, setName] = useState('');
  const [address, setAddress] = useState('');

  useEffect(() => {
    if (open) {
      setName(initialData?.name ?? '');
      setAddress(initialData?.address ?? '');
    }
  }, [open, initialData]);

  const handleSubmit = () => {
    if (!name.trim()) return;
    const data = { name: name.trim(), address: address.trim() || null };
    if (initialData) {
      onUpdate(data as OrganizationUpdate);
    } else {
      onCreate(data);
    }
    onClose();
  };

  return (
    <Dialog open={open} onClose={onClose} maxWidth="sm" fullWidth>
      <DialogTitle>
        {initialData ? 'Редактировать организацию' : 'Новая организация'}
      </DialogTitle>
      <DialogContent sx={{ pt: 3 }}>
        <Stack spacing={2}>
          <TextField
            label="Название"
            fullWidth
            value={name}
            onChange={(e) => setName(e.target.value)}
            required
          />
          <TextField
            label="Адрес"
            fullWidth
            value={address}
            onChange={(e) => setAddress(e.target.value)}
            multiline
            rows={2}
          />
        </Stack>
      </DialogContent>
      <DialogActions>
        <Button onClick={onClose}>Отмена</Button>
        <Button onClick={handleSubmit} variant="contained" disabled={!name.trim()}>
          {initialData ? 'Сохранить' : 'Создать'}
        </Button>
      </DialogActions>
    </Dialog>
  );
}

// ── Dialog для создания/редактирования предприятия/подразделения ────

function EntityDialog({
  type,
  initialData,
  onClose,
  onSubmit,
  onCreate,
}: {
  type: 'enterprise' | 'department';
  initialData: EnterpriseItem | DepartmentItem | null;
  onClose: () => void;
  onSubmit: (data: any) => void;
  onCreate: (data: any) => void;
}) {
  const [name, setName] = useState('');
  const [address, setAddress] = useState('');

  useEffect(() => {
    if (type === 'department') {
      setAddress('');
    } else {
      setAddress(initialData && 'address' in initialData ? initialData.address ?? '' : '');
    }
  }, [type, initialData]);

  useEffect(() => {
    if (initialData) {
      setName(initialData.name);
    }
  }, [initialData]);

  const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!name.trim()) return;
    const data = type === 'enterprise'
      ? { name: name.trim(), address: address.trim() || null }
      : { name: name.trim() };
    if (initialData) {
      onSubmit(data);
    } else {
      onCreate(data);
    }
    onClose();
  };

  return (
    <Box component="form" id="entity-form" onSubmit={handleSubmit}>
      <Stack spacing={2}>
        <TextField
          label="Название"
          fullWidth
          value={name}
          onChange={(e) => setName(e.target.value)}
          required
        />
        {type === 'enterprise' && (
          <TextField
            label="Адрес"
            fullWidth
            value={address}
            onChange={(e) => setAddress(e.target.value)}
            multiline
            rows={2}
          />
        )}
      </Stack>
    </Box>
  );
}

// ── Главная страница ────────────────────────────────────────────────

export default function OrganizationsPage() {
  const queryClient = useQueryClient();
  const user = authStore((s) => s.user);
  const isAdmin = user?.roles?.includes('admin') ?? false;
  const [selectedOrgId, setSelectedOrgId] = useState<string | null>(null);
  const [dialogOpen, setDialogOpen] = useState(false);
  const [editingOrg, setEditingOrg] = useState<Organization | null>(null);
  // Enterprise/Department dialogs
  const [entityDialogOpen, setEntityDialogOpen] = useState(false);
  const [entityType, setEntityType] = useState<'enterprise' | 'department' | null>(null);
  const [entityParentId, setEntityParentId] = useState<string | null>(null);
  const [entityEditing, setEntityEditing] = useState<EnterpriseItem | DepartmentItem | null>(null);
  const [moreAnchor, setMoreAnchor] = useState<HTMLElement | null>(null);
  const [moreType, setMoreType] = useState<'org' | 'ent' | 'dept' | null>(null);
  const [moreItem, setMoreItem] = useState<Organization | EnterpriseItem | DepartmentItem | null>(null);

  // Expanded nodes in the tree
  const [expandedNodes, setExpandedNodes] = useState<Set<string>>(new Set());

  const toggleNode = useCallback((id: string) => {
    setExpandedNodes((prev) => {
      const next = new Set(prev);
      if (next.has(id)) {
        next.delete(id);
      } else {
        next.add(id);
      }
      return next;
    });
  }, []);

  const { data: tree, isLoading } = useQuery({
    queryKey: ['organizations-tree'],
    queryFn: getOrganizationsTree,
  });

  const createMutation = useMutation({
    mutationFn: createOrganization,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['organizations-tree'] });
    },
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось создать организацию'));
    },
  });

  const updateMutation = useMutation({
    mutationFn: ({ id, data }: { id: string; data: OrganizationUpdate }) =>
      updateOrganization(id, data),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['organizations-tree'] });
    },
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось сохранить организацию'));
    },
  });

  const deleteMutation = useMutation({
    mutationFn: deleteOrganization,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['organizations-tree'] });
      if (selectedOrgId) setSelectedOrgId(null);
    },
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось удалить организацию'));
    },
  });

  const createEntMutation = useMutation({
    mutationFn: ({ orgId, data }: { orgId: string; data: { name: string; address?: string | null } }) =>
      createEnterprise(orgId, data),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['organizations-tree'] }),
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось создать предприятие'));
    },
  });

  const updateEntMutation = useMutation({
    mutationFn: ({ id, data }: { id: string; data: { name?: string; address?: string | null; is_active?: boolean } }) =>
      updateEnterprise(id, data),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['organizations-tree'] }),
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось сохранить предприятие'));
    },
  });

  const deleteEntMutation = useMutation({
    mutationFn: deleteEnterprise,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['organizations-tree'] });
      if (selectedOrgId) setSelectedOrgId(null);
    },
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось удалить предприятие'));
    },
  });

  const createDeptMutation = useMutation({
    mutationFn: ({ entId, data }: { entId: string; data: { name: string; parent_id?: string | null; order_index?: number } }) =>
      createDepartment(entId, data),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['organizations-tree'] }),
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось создать подразделение'));
    },
  });

  const updateDeptMutation = useMutation({
    mutationFn: ({ id, data }: { id: string; data: { name?: string; order_index?: number; is_active?: boolean } }) =>
      updateDepartment(id, data),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['organizations-tree'] }),
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось сохранить подразделение'));
    },
  });

  const deleteDeptMutation = useMutation({
    mutationFn: deleteDepartment,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['organizations-tree'] });
      if (selectedOrgId) setSelectedOrgId(null);
    },
    onError: (err) => {
      window.alert(getApiErrorMessage(err, 'Не удалось удалить подразделение'));
    },
  });

  const handleCreate = useCallback((data: OrganizationCreate) => {
    createMutation.mutate(data);
  }, []);

  const handleUpdate = useCallback((data: OrganizationUpdate) => {
    if (!editingOrg) return;
    updateMutation.mutate({ id: editingOrg.id, data });
  }, [editingOrg]);

  const handleDelete = useCallback((id: string) => {
    if (window.confirm('Удалить организацию?')) {
      deleteMutation.mutate(id);
    }
  }, []);

  const handleEdit = useCallback((org: Organization) => {
    setEditingOrg(org);
    setDialogOpen(true);
  }, []);

  const handleCloseDialog = useCallback(() => {
    setDialogOpen(false);
    setEditingOrg(null);
  }, []);

  // ── Enterprise/Department handlers ────────────────────────────────

  const openEntityDialog = useCallback((type: 'enterprise' | 'department', parentId: string) => {
    setEntityType(type);
    setEntityParentId(parentId);
    setEntityEditing(null);
    setEntityDialogOpen(true);
  }, []);

  const handleCreateEnterprise = useCallback((data: { name: string; address?: string | null }) => {
    if (!entityParentId) return;
    createEntMutation.mutate({ orgId: entityParentId, data });
    setEntityDialogOpen(false);
  }, [entityParentId]);

  const handleUpdateEnterprise = useCallback((data: { name?: string; address?: string | null }) => {
    if (!entityEditing) return;
    updateEntMutation.mutate({ id: entityEditing.id, data });
    setEntityDialogOpen(false);
  }, [entityEditing]);

  const handleDeleteEnterprise = useCallback((id: string) => {
    if (window.confirm('Удалить предприятие?')) {
      deleteEntMutation.mutate(id);
    }
    setMoreAnchor(null);
  }, []);

  const handleCreateDepartment = useCallback((data: { name: string; parent_id?: string | null; order_index?: number }) => {
    if (!entityParentId) return;
    createDeptMutation.mutate({ entId: entityParentId, data });
    setEntityDialogOpen(false);
  }, [entityParentId]);

  const handleUpdateDepartment = useCallback((data: { name?: string; order_index?: number }) => {
    if (!entityEditing) return;
    updateDeptMutation.mutate({ id: entityEditing.id, data });
    setEntityDialogOpen(false);
  }, [entityEditing]);

  const handleDeleteDepartment = useCallback((id: string) => {
    if (window.confirm('Удалить подразделение?')) {
      deleteDeptMutation.mutate(id);
    }
    setMoreAnchor(null);
  }, []);

  const handleMoreClick = useCallback((event: React.MouseEvent<HTMLElement>, type: 'org' | 'ent' | 'dept', item: Organization | EnterpriseItem | DepartmentItem) => {
    event.stopPropagation();
    setMoreType(type);
    setMoreItem(item);
    setMoreAnchor(event.currentTarget);
  }, []);

  const handleCloseMore = useCallback(() => {
    setMoreAnchor(null);
    setMoreType(null);
    setMoreItem(null);
  }, []);

  // Flatten tree for table view
  type FlatItem = {
    id: string;
    name: string;
    enterprise?: string;
    department?: string;
    is_active: boolean;
    type: 'organization' | 'enterprise' | 'department';
  };

  const flattenTree = (items: typeof tree): FlatItem[] => {
    if (!items) return [];
    const result: FlatItem[] = [];
    for (const org of items) {
      result.push({ id: org.id, name: org.name, is_active: org.is_active, type: 'organization' });
      for (const ent of org.enterprises) {
        result.push({ id: ent.id, name: ent.name, enterprise: org.name, is_active: ent.is_active, type: 'enterprise' });
        for (const dept of ent.departments) {
          result.push({ id: dept.id, name: dept.name, enterprise: org.name, department: ent.name, is_active: dept.is_active, type: 'department' });
          for (const child of dept.children ?? []) {
            result.push({ id: child.id, name: child.name, enterprise: org.name, department: ent.name, is_active: child.is_active, type: 'department' });
          }
        }
      }
    }
    return result;
  };

  const flatData = flattenTree(tree);

  // ── Детали выбранного элемента ────────────────────────────────────

  const findOrg = (id: string) => tree?.find((o) => o.id === id);
  const findEnt = (orgId: string, id: string) => findOrg(orgId)?.enterprises.find((e) => e.id === id);
  const findDept = (orgId: string, entId: string, id: string) =>
    findEnt(orgId, entId)?.departments.find((d) => d.id === id);

  function renderDetailView() {
    // Нет выбора — показываем приветствие
    if (!selectedOrgId) {
      return (
        <Paper sx={{ borderRadius: 2, overflow: 'hidden', display: 'flex', alignItems: 'center', justifyContent: 'center', minHeight: 400 }}>
          <Box sx={{ textAlign: 'center', py: 6 }}>
            <CorporateFare sx={{ fontSize: 64, color: 'text.disabled', mb: 2 }} />
            <Typography variant="h6" color="text.disabled">
              Выберите элемент в дереве
            </Typography>
            <Typography variant="body2" color="text.disabled" sx={{ mt: 1 }}>
              Для просмотра деталей
            </Typography>
          </Box>
        </Paper>
      );
    }

    // Проверяем, что выбранная организация существует
    const selectedOrg = findOrg(selectedOrgId);
    if (selectedOrg) {
      // ── Выбрана организация — показываем предприятия ─────────────
      return (
        <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
          <Box sx={{ px: 2, py: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Box>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {selectedOrg.name}
              </Typography>
              <Typography variant="caption" color="text.secondary">
                {selectedOrg.enterprises.length} предприятий
              </Typography>
            </Box>
            {isAdmin && (
              <Stack direction="row" spacing={0.5}>
                <Button size="small" variant="outlined" startIcon={<Add />} onClick={() => openEntityDialog('enterprise', selectedOrgId)}>
                  Предприятие
                </Button>
                <IconButton size="small" onClick={(e) => handleMoreClick(e, 'org', selectedOrg)}>
                  <MoreVert fontSize="small" />
                </IconButton>
              </Stack>
            )}
          </Box>
          <Divider />
          {selectedOrg.enterprises.length === 0 ? (
            <Box sx={{ p: 4, textAlign: 'center' }}>
              <Typography variant="body2" color="text.disabled">Нет предприятий</Typography>
            </Box>
          ) : (
            <TableContainer>
              <Table>
                <TableHead>
                  <TableRow>
                    <TableCell>Название</TableCell>
                    <TableCell>Адрес</TableCell>
                    <TableCell>Подразделений</TableCell>
                    <TableCell>Статус</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {selectedOrg.enterprises.map((ent) => (
                    <TableRow
                      key={ent.id}
                      hover
                      sx={{ cursor: 'pointer' }}
                      onClick={() => setSelectedOrgId(ent.id)}
                    >
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {ent.name}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2" color="text.secondary">
                          {ent.address || '—'}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2">
                          {ent.departments.length}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={ent.is_active ? 'Активно' : 'Неактивно'}
                          size="small"
                          color={ent.is_active ? 'success' : 'default'}
                        />
                      </TableCell>
                      <TableCell onClick={(e) => e.stopPropagation()}>
                        {isAdmin && (
                          <IconButton size="small" onClick={(e) => handleMoreClick(e, 'ent', ent)}>
                            <MoreVert fontSize="small" />
                          </IconButton>
                        )}
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          )}
        </Paper>
      );
    }

    // Проверяем предприятие
    const selectedOrgParent = tree?.find((o) => o.enterprises.some((e) => e.id === selectedOrgId));
    if (selectedOrgParent) {
      const selectedEnt = findEnt(selectedOrgParent.id, selectedOrgId);
      if (selectedEnt) {
        // ── Выбрано предприятие — показываем подразделения ─────────
        return (
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>
                {selectedOrgParent.name}
              </Typography>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {selectedEnt.name}
              </Typography>
              <Typography variant="body2" color="text.secondary">
                {selectedEnt.address || '—'}
              </Typography>
            </Box>
            {isAdmin && (
              <Box sx={{ px: 2, pb: 1, display: 'flex', gap: 1 }}>
                <Button size="small" variant="outlined" startIcon={<Add />} onClick={() => openEntityDialog('department', selectedOrgId)}>
                  Подразделение
                </Button>
                <IconButton size="small" onClick={(e) => handleMoreClick(e, 'ent', selectedEnt)}>
                  <MoreVert fontSize="small" />
                </IconButton>
              </Box>
            )}
            <Divider />
            {selectedEnt.departments.length === 0 ? (
              <Box sx={{ p: 4, textAlign: 'center' }}>
                <Typography variant="body2" color="text.disabled">Нет подразделений</Typography>
              </Box>
            ) : (
              <TableContainer>
                <Table>
                  <TableHead>
                    <TableRow>
                      <TableCell>Название</TableCell>
                      <TableCell>Дочерних подразделений</TableCell>
                      <TableCell>Статус</TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {selectedEnt.departments.map((dept) => {
                      const childCount = (dept.children?.length ?? 0);
                      return (
                        <TableRow
                          key={dept.id}
                          hover
                          sx={{ cursor: 'pointer' }}
                          onClick={() => setSelectedOrgId(dept.id)}
                        >
                          <TableCell>
                            <Typography variant="body2" sx={{ fontWeight: 500 }}>
                              {dept.name}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <Typography variant="body2">{childCount}</Typography>
                          </TableCell>
                          <TableCell>
                            <Chip
                              label={dept.is_active ? 'Активно' : 'Неактивно'}
                              size="small"
                              color={dept.is_active ? 'success' : 'default'}
                            />
                          </TableCell>
                          <TableCell onClick={(e) => e.stopPropagation()}>
                            {isAdmin && (
                              <IconButton size="small" onClick={(e) => handleMoreClick(e, 'dept', dept)}>
                                <MoreVert fontSize="small" />
                              </IconButton>
                            )}
                          </TableCell>
                        </TableRow>
                      );
                    })}
                  </TableBody>
                </Table>
              </TableContainer>
            )}
          </Paper>
        );
      }
    }

    // Проверяем подразделение
    const selectedDeptParentOrg = tree?.find((o) =>
      o.enterprises.some((e) => e.departments.some((d) => d.id === selectedOrgId))
    );
    if (selectedDeptParentOrg) {
      const selectedEntParent = selectedDeptParentOrg.enterprises.find((e) =>
        e.departments.some((d) => d.id === selectedOrgId)
      );
      if (selectedEntParent) {
        const selectedDept = findDept(selectedDeptParentOrg.id, selectedEntParent.id, selectedOrgId);
        if (selectedDept) {
          // ── Выбрано подразделение ────────────────────────────────
          const childCount = (selectedDept.children?.length ?? 0);
          return (
            <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
              <Box sx={{ px: 2, py: 2 }}>
                <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>
                  {selectedDeptParentOrg.name} / {selectedEntParent.name}
                </Typography>
                <Typography variant="h6" sx={{ fontWeight: 600 }}>
                  {selectedDept.name}
                </Typography>
              </Box>
              <Divider />
              <Box sx={{ p: 2, display: 'flex', gap: 1 }}>
                <IconButton size="small" onClick={(e) => handleMoreClick(e, 'dept', selectedDept)}>
                  <MoreVert fontSize="small" />
                </IconButton>
              </Box>
              <Box sx={{ p: 2 }}>
                <Grid container spacing={2}>
                  <Grid item xs={4}>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Статус</Typography>
                    <Chip label={selectedDept.is_active ? 'Активно' : 'Неактивно'} size="small" color={selectedDept.is_active ? 'success' : 'default'} />
                  </Grid>
                  <Grid item xs={4}>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Дочерних подразделений</Typography>
                    <Typography variant="h6">{childCount}</Typography>
                  </Grid>
                  <Grid item xs={4}>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Родитель</Typography>
                    <Typography variant="body2" sx={{ fontWeight: 500 }}>{selectedEntParent.name}</Typography>
                  </Grid>
                </Grid>
              </Box>
            </Paper>
          );
        }
      }
    }

    // Непонятный ID — сбрасываем
    setSelectedOrgId(null);
    return (
      <Paper sx={{ borderRadius: 2, overflow: 'hidden', display: 'flex', alignItems: 'center', justifyContent: 'center', minHeight: 400 }}>
        <Typography variant="body2" color="text.disabled">Элемент не найден</Typography>
      </Paper>
    );
  }

  if (isLoading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box>
      <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 3 }}>
        <Typography variant="h5" sx={{ fontWeight: 600 }}>
          Организации, предприятия и подразделения
        </Typography>
        {isAdmin && (
          <Button
            variant="contained"
            startIcon={<Add />}
            onClick={() => { setEditingOrg(null); setDialogOpen(true); }}
          >
            Новая организация
          </Button>
        )}
      </Box>

      <Grid container spacing={3}>
        {/* Левая панель — дерево */}
        <Grid item xs={12} md={4}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Дерево организаций
              </Typography>
            </Box>
            <Divider />

            <Box sx={{ maxHeight: 600, overflow: 'auto' }}>
              <List sx={{ py: 1 }}>
                {tree?.map((org) => {
                  const isOrgExpanded = expandedNodes.has(org.id);
                  const hasOrgChildren = org.enterprises.length > 0;

                  return (
                    <Box key={org.id}>
                      <ListItem disablePadding>
                        <ListItemButton
                          selected={selectedOrgId === org.id}
                          onClick={() => setSelectedOrgId(org.id)}
                          sx={{
                            '&.Mui-selected': {
                              backgroundColor: 'rgba(13, 148, 136, 0.08)',
                              '&:hover': { backgroundColor: 'rgba(13, 148, 136, 0.12)' },
                            },
                          }}
                        >
                          {hasOrgChildren && (
                            <IconButton
                              size="small"
                              onClick={(e) => {
                                e.stopPropagation();
                                toggleNode(org.id);
                              }}
                              sx={{ mr: -0.5 }}
                            >
                              {isOrgExpanded ? <ExpandMore fontSize="small" /> : <ChevronRight fontSize="small" />}
                            </IconButton>
                          )}
                          <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
                            <CorporateFare fontSize="small" color="primary" />
                          </ListItemIcon>
                          <ListItemText
                            primary={org.name}
                            primaryTypographyProps={{ fontWeight: 600, fontSize: '0.9rem' }}
                          />
                          <Chip label="Организация" size="small" color="primary" variant="outlined" />
                        </ListItemButton>
                      </ListItem>

                      {isOrgExpanded && (
                        <Box>
                          {org.enterprises.map((ent) => {
                            const isEntExpanded = expandedNodes.has(ent.id);
                            const hasEntChildren = ent.departments.length > 0;

                            return (
                              <Box key={ent.id}>
                                <ListItem disablePadding sx={{ pl: 3 }}>
                                  {hasEntChildren && (
                                    <IconButton
                                      size="small"
                                      onClick={(e) => {
                                        e.stopPropagation();
                                        toggleNode(ent.id);
                                      }}
                                      sx={{ mr: -0.5 }}
                                    >
                                      {isEntExpanded ? <ExpandMore fontSize="small" /> : <ChevronRight fontSize="small" />}
                                    </IconButton>
                                  )}
                                  <ListItemButton onClick={() => setSelectedOrgId(ent.id)}>
                                    <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
                                      <Business fontSize="small" color="action" />
                                    </ListItemIcon>
                                    <ListItemText
                                      primary={ent.name}
                                      primaryTypographyProps={{ fontSize: '0.85rem' }}
                                    />
                                    <Chip label="Предприятие" size="small" variant="outlined" />
                                  </ListItemButton>
                                </ListItem>

                                {isEntExpanded && (
                                  <Box>
                                    {ent.departments.map((dept) => {
                                      const isDeptExpanded = expandedNodes.has(dept.id);
                                      const hasDeptChildren = (dept.children?.length ?? 0) > 0;

                                      return (
                                        <Box key={dept.id}>
                                          <ListItem disablePadding sx={{ pl: 6 }}>
                                            {hasDeptChildren && (
                                              <IconButton
                                                size="small"
                                                onClick={(e) => {
                                                  e.stopPropagation();
                                                  toggleNode(dept.id);
                                                }}
                                                sx={{ mr: -0.5 }}
                                              >
                                                {isDeptExpanded ? <ExpandMore fontSize="small" /> : <ChevronRight fontSize="small" />}
                                              </IconButton>
                                            )}
                                            <ListItemButton onClick={() => setSelectedOrgId(dept.id)}>
                                              <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
                                                <Business fontSize="small" color="action" />
                                              </ListItemIcon>
                                              <ListItemText primary={dept.name} primaryTypographyProps={{ fontSize: '0.8rem' }} />
                                            </ListItemButton>
                                          </ListItem>
                                          {isDeptExpanded &&
                                            dept.children?.map((child) => (
                                              <ListItem key={child.id} disablePadding sx={{ pl: 9 }}>
                                                <ListItemButton onClick={() => setSelectedOrgId(child.id)}>
                                                  <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
                                                    <Business fontSize="small" color="action" />
                                                  </ListItemIcon>
                                                  <ListItemText primary={child.name} primaryTypographyProps={{ fontSize: '0.8rem' }} />
                                                </ListItemButton>
                                              </ListItem>
                                            ))}
                                        </Box>
                                      );
                                    })}
                                  </Box>
                                )}
                              </Box>
                            );
                          })}

                          {org.enterprises.length === 0 && (
                            <ListItem sx={{ pl: 3 }}>
                              <Typography variant="body2" color="text.disabled">Нет предприятий</Typography>
                            </ListItem>
                          )}
                        </Box>
                      )}
                    </Box>
                  );
                })}

                {tree?.length === 0 && (
                  <ListItem>
                    <Typography variant="body2" color="text.disabled">Нет организаций</Typography>
                  </ListItem>
                )}
              </List>
            </Box>
          </Paper>
        </Grid>

        {/* Правая панель — детали выбранного элемента */}
        <Grid item xs={12} md={8}>
          {renderDetailView()}
        </Grid>
      </Grid>

      <OrganizationDialog
        open={dialogOpen}
        onClose={handleCloseDialog}
        onCreate={handleCreate}
        onUpdate={handleUpdate}
        initialData={editingOrg}
      />

      {/* Entity dialog (enterprise / department) */}
      <Dialog open={entityDialogOpen} onClose={() => setEntityDialogOpen(false)} maxWidth="sm" fullWidth>
        <DialogTitle>
          {entityType === 'enterprise'
            ? (entityEditing ? 'Редактировать предприятие' : 'Новое предприятие')
            : (entityEditing ? 'Редактировать подразделение' : 'Новое подразделение')}
        </DialogTitle>
        <DialogContent sx={{ pt: 3 }}>
          <EntityDialog
            type={entityType!}
            initialData={entityEditing}
            onClose={() => setEntityDialogOpen(false)}
            onSubmit={entityType === 'enterprise' ? handleUpdateEnterprise : handleUpdateDepartment}
            onCreate={entityType === 'enterprise' ? handleCreateEnterprise : handleCreateDepartment}
          />
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setEntityDialogOpen(false)}>Отмена</Button>
          <Button type="submit" form="entity-form" variant="contained">
            {entityEditing ? 'Сохранить' : 'Создать'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* More menu */}
      <Menu anchorEl={moreAnchor} open={Boolean(moreAnchor)} onClose={handleCloseMore}>
        {moreType === 'org' && (
          <>
            <MenuItem onClick={() => { handleEdit(moreItem as Organization); handleCloseMore(); }}>
              <Edit fontSize="small" sx={{ mr: 1 }} /> Редактировать
            </MenuItem>
            <MenuItem onClick={() => { handleDelete((moreItem as Organization).id); handleCloseMore(); }} sx={{ color: 'error.main' }}>
              <Delete fontSize="small" sx={{ mr: 1 }} /> Удалить
            </MenuItem>
          </>
        )}
        {moreType === 'ent' && (
          <>
            <MenuItem onClick={() => {
              setEntityType('enterprise');
              setEntityEditing(moreItem as EnterpriseItem);
              setEntityDialogOpen(true);
              handleCloseMore();
            }}>
              <Edit fontSize="small" sx={{ mr: 1 }} /> Редактировать
            </MenuItem>
            <MenuItem onClick={() => { handleDeleteEnterprise((moreItem as EnterpriseItem).id); handleCloseMore(); }} sx={{ color: 'error.main' }}>
              <Delete fontSize="small" sx={{ mr: 1 }} /> Удалить
            </MenuItem>
          </>
        )}
        {moreType === 'dept' && (
          <>
            <MenuItem onClick={() => {
              setEntityType('department');
              setEntityEditing(moreItem as DepartmentItem);
              setEntityDialogOpen(true);
              handleCloseMore();
            }}>
              <Edit fontSize="small" sx={{ mr: 1 }} /> Редактировать
            </MenuItem>
            <MenuItem onClick={() => { handleDeleteDepartment((moreItem as DepartmentItem).id); handleCloseMore(); }} sx={{ color: 'error.main' }}>
              <Delete fontSize="small" sx={{ mr: 1 }} /> Удалить
            </MenuItem>
          </>
        )}
      </Menu>
    </Box>
  );
}
