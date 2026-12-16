import { useState, useEffect } from 'react';
import {
  Box,
  Paper,
  Typography,
  Button,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Chip,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  Stack,
  Alert,
  CircularProgress,
  IconButton,
  Tooltip,
} from '@mui/material';
import {
  Engineering as EngineeringIcon,
  Add as AddIcon,
  Edit as EditIcon,
  Delete as DeleteIcon,
} from '@mui/icons-material';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import PageHeader from '@/components/PageHeader';
import { getApiErrorMessage } from '@/api/client';
import { toastStore } from '@/stores/toastStore';
import {
  getContractors,
  createContractor,
  updateContractor,
  deleteContractor,
} from '@/api/contractors';
import type {
  ContractorOrganization,
  ContractorOrganizationCreate,
  ContractorOrganizationUpdate,
} from '@/types/contractor';

function ContractorDialog({
  open,
  onClose,
  onCreate,
  onUpdate,
  initialData,
  saving,
}: {
  open: boolean;
  onClose: () => void;
  onCreate: (data: ContractorOrganizationCreate) => void;
  onUpdate: (data: ContractorOrganizationUpdate) => void;
  initialData?: ContractorOrganization | null;
  saving: boolean;
}) {
  const [name, setName] = useState('');
  const [inn, setInn] = useState('');
  const [responsiblePerson, setResponsiblePerson] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [isActive, setIsActive] = useState(true);

  useEffect(() => {
    if (open) {
      setName(initialData?.name ?? '');
      setInn(initialData?.inn ?? '');
      setResponsiblePerson(initialData?.responsible_person ?? '');
      setPhone(initialData?.phone ?? '');
      setEmail(initialData?.email ?? '');
      setIsActive(initialData?.is_active ?? true);
    }
  }, [open, initialData]);

  const handleSubmit = () => {
    if (!name.trim()) return;
    const payload = {
      name: name.trim(),
      inn: inn.trim() || null,
      responsible_person: responsiblePerson.trim() || null,
      phone: phone.trim() || null,
      email: email.trim() || null,
    };
    if (initialData) {
      onUpdate({
        ...payload,
        is_active: isActive,
      });
    } else {
      onCreate(payload);
    }
  };

  return (
    <Dialog
      open={open}
      onClose={onClose}
      maxWidth="sm"
      fullWidth
      PaperProps={{ sx: { minHeight: 560 } }}
    >
      <DialogTitle>
        {initialData ? 'Редактировать подрядную организацию' : 'Новая подрядная организация'}
      </DialogTitle>
      <DialogContent sx={{ pt: 5, px: 3 }}>
        <Stack spacing={2.5} sx={{ pt: 1 }}>
          <TextField
            label="Наименование организации"
            fullWidth
            value={name}
            onChange={(e) => setName(e.target.value)}
            required
            autoFocus
          />
          <TextField
            label="ИНН"
            fullWidth
            value={inn}
            onChange={(e) => setInn(e.target.value)}
          />
          <TextField
            label="Ответственный руководитель"
            fullWidth
            value={responsiblePerson}
            onChange={(e) => setResponsiblePerson(e.target.value)}
          />
          <TextField
            label="Телефон"
            fullWidth
            value={phone}
            onChange={(e) => setPhone(e.target.value)}
          />
          <TextField
            label="Электронная почта"
            type="email"
            fullWidth
            value={email}
            onChange={(e) => setEmail(e.target.value)}
          />
          {initialData && (
            <TextField
              select
              label="Статус"
              value={isActive ? 'active' : 'inactive'}
              onChange={(e) => setIsActive(e.target.value === 'active')}
              SelectProps={{ native: true }}
            >
              <option value="active">Активна</option>
              <option value="inactive">Неактивна</option>
            </TextField>
          )}
        </Stack>
      </DialogContent>
      <DialogActions sx={{ px: 3, pb: 2 }}>
        <Button onClick={onClose} disabled={saving}>
          Отмена
        </Button>
        <Button
          variant="contained"
          onClick={handleSubmit}
          disabled={saving || !name.trim()}
        >
          {saving ? 'Сохранение...' : 'Сохранить'}
        </Button>
      </DialogActions>
    </Dialog>
  );
}

export default function ContractorsPage() {
  const queryClient = useQueryClient();
  const [dialogOpen, setDialogOpen] = useState(false);
  const [editing, setEditing] = useState<ContractorOrganization | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<ContractorOrganization | null>(null);

  const { data: contractors = [], isLoading, error } = useQuery({
    queryKey: ['contractors', 'all'],
    queryFn: () => getContractors(false),
  });

  const invalidate = () => queryClient.invalidateQueries({ queryKey: ['contractors'] });

  const createMutation = useMutation({
    mutationFn: createContractor,
    onSuccess: () => {
      invalidate();
      setDialogOpen(false);
      toastStore.getState().addToast({ message: 'Подрядная организация добавлена', type: 'success' });
    },
    onError: (err) => {
      toastStore.getState().addToast({ message: getApiErrorMessage(err, 'Ошибка создания'), type: 'error' });
    },
  });

  const updateMutation = useMutation({
    mutationFn: ({ id, data }: { id: string; data: ContractorOrganizationUpdate }) =>
      updateContractor(id, data),
    onSuccess: () => {
      invalidate();
      setDialogOpen(false);
      setEditing(null);
      toastStore.getState().addToast({ message: 'Изменения сохранены', type: 'success' });
    },
    onError: (err) => {
      toastStore.getState().addToast({ message: getApiErrorMessage(err, 'Ошибка сохранения'), type: 'error' });
    },
  });

  const deleteMutation = useMutation({
    mutationFn: deleteContractor,
    onSuccess: () => {
      invalidate();
      setDeleteTarget(null);
      toastStore.getState().addToast({ message: 'Подрядная организация удалена', type: 'success' });
    },
    onError: (err) => {
      toastStore.getState().addToast({ message: getApiErrorMessage(err, 'Ошибка удаления'), type: 'error' });
    },
  });

  const saving = createMutation.isPending || updateMutation.isPending;

  return (
    <Box>
      <PageHeader
        icon={<EngineeringIcon sx={{ fontSize: 32 }} />}
        title="Подрядные организации"
        subtitle="Справочник организаций-подрядчиков, выполняющих работы на инспектируемых объектах."
      />

      {error && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {getApiErrorMessage(error, 'Ошибка загрузки подрядных организаций')}
        </Alert>
      )}

      <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
        <Box sx={{ px: 2.5, py: 2, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <Typography variant="h6" sx={{ fontWeight: 600 }}>
            Список подрядных организаций
          </Typography>
          <Button
            variant="contained"
            startIcon={<AddIcon />}
            onClick={() => {
              setEditing(null);
              setDialogOpen(true);
            }}
          >
            Добавить
          </Button>
        </Box>
        <TableContainer>
          <Table size="small">
            <TableHead>
              <TableRow>
                <TableCell>Наименование организации</TableCell>
                <TableCell>ИНН</TableCell>
                <TableCell>Ответственный руководитель</TableCell>
                <TableCell>Телефон</TableCell>
                <TableCell>Электронная почта</TableCell>
                <TableCell>Статус</TableCell>
                <TableCell align="right">Действия</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {isLoading && (
                <TableRow>
                  <TableCell colSpan={7} align="center" sx={{ py: 4 }}>
                    <CircularProgress size={28} />
                  </TableCell>
                </TableRow>
              )}
              {!isLoading && contractors.length === 0 && (
                <TableRow>
                  <TableCell colSpan={7} align="center" sx={{ py: 4 }}>
                    <Typography variant="body2" color="text.secondary">
                      Подрядных организаций пока нет
                    </Typography>
                  </TableCell>
                </TableRow>
              )}
              {contractors.map((c) => (
                <TableRow key={c.id} hover>
                  <TableCell>
                    <Typography variant="body2" sx={{ fontWeight: 600 }}>
                      {c.name}
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Typography variant="body2" color="text.secondary">
                      {c.inn || '—'}
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Typography variant="body2" color="text.secondary">
                      {c.responsible_person || '—'}
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Typography variant="body2" color="text.secondary">
                      {c.phone || '—'}
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Typography variant="body2" color="text.secondary">
                      {c.email || '—'}
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Chip
                      size="small"
                      label={c.is_active ? 'Активна' : 'Неактивна'}
                      color={c.is_active ? 'success' : 'default'}
                      variant={c.is_active ? 'filled' : 'outlined'}
                    />
                  </TableCell>
                  <TableCell align="right">
                    <Tooltip title="Редактировать">
                      <IconButton
                        size="small"
                        onClick={() => {
                          setEditing(c);
                          setDialogOpen(true);
                        }}
                      >
                        <EditIcon fontSize="small" />
                      </IconButton>
                    </Tooltip>
                    <Tooltip title="Удалить">
                      <IconButton size="small" color="error" onClick={() => setDeleteTarget(c)}>
                        <DeleteIcon fontSize="small" />
                      </IconButton>
                    </Tooltip>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </TableContainer>
      </Paper>

      <ContractorDialog
        open={dialogOpen}
        onClose={() => {
          setDialogOpen(false);
          setEditing(null);
        }}
        onCreate={(data) => createMutation.mutate(data)}
        onUpdate={(data) => {
          if (editing) updateMutation.mutate({ id: editing.id, data });
        }}
        initialData={editing}
        saving={saving}
      />

      <Dialog open={Boolean(deleteTarget)} onClose={() => setDeleteTarget(null)} maxWidth="xs" fullWidth>
        <DialogTitle>Удалить подрядную организацию?</DialogTitle>
        <DialogContent>
          <Typography variant="body2">
            Организация «{deleteTarget?.name}» будет удалена. Если она используется в инспекциях,
            удаление будет недоступно — тогда деактивируйте её.
          </Typography>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2 }}>
          <Button onClick={() => setDeleteTarget(null)} disabled={deleteMutation.isPending}>
            Отмена
          </Button>
          <Button
            color="error"
            variant="contained"
            onClick={() => deleteTarget && deleteMutation.mutate(deleteTarget.id)}
            disabled={deleteMutation.isPending}
          >
            Удалить
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
