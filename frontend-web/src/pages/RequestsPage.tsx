import { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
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
  Divider,
  Alert,
  Grid,
  Card,
  CardContent,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  SelectChangeEvent,
} from '@mui/material';
import {
  Search as SearchIcon,
  CheckCircle as CheckCircleIcon,
  Cancel as CancelIcon,
  Delete as DeleteIcon,
  Visibility as VisibilityIcon,
  Pending as PendingIcon,
  HowToReg as HowToRegIcon,
} from '@mui/icons-material';
import {
  getRegistrationRequests,
  approveRegistrationRequest,
  rejectRegistrationRequest,
  deleteRegistrationRequest,
  type RegistrationRequest,
} from '@/api/registration';
import { toastStore } from '@/stores/toastStore';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';
import PageHeader from '@/components/PageHeader';

const statusLabels: Record<string, string> = {
  pending: 'Ожидает',
  approved: 'Одобрена',
  rejected: 'Отклонена',
};

const statusColors: Record<string, 'warning' | 'success' | 'error' | 'default'> = {
  pending: 'warning',
  approved: 'success',
  rejected: 'error',
};

export default function RequestsPage() {
  const navigate = useNavigate();
  const [requests, setRequests] = useState<RegistrationRequest[]>([]);
  const [total, setTotal] = useState(0);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [isLoading, setIsLoading] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [selectedRequest, setSelectedRequest] = useState<RegistrationRequest | null>(null);
  const [openDialog, setOpenDialog] = useState(false);
  const [openRejectDialog, setOpenRejectDialog] = useState(false);
  const [rejectReason, setRejectReason] = useState('');
  const [approveSuccess, setApproveSuccess] = useState(false);

  const fetchRequests = async () => {
    setIsLoading(true);
    try {
      const response = await getRegistrationRequests(statusFilter === 'all' ? undefined : statusFilter);
      setRequests(response.items);
      setTotal(response.total);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки заявок';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    fetchRequests();
  }, [statusFilter]);

  useRefreshOnFocus(fetchRequests);

  const handleOpenDialog = (request: RegistrationRequest) => {
    setSelectedRequest(request);
    setOpenDialog(true);
  };

  const handleCloseDialog = () => {
    setOpenDialog(false);
    setSelectedRequest(null);
  };

  const handleOpenRejectDialog = (request: RegistrationRequest) => {
    setSelectedRequest(request);
    setOpenRejectDialog(true);
  };

  const handleCloseRejectDialog = () => {
    setOpenRejectDialog(false);
    setSelectedRequest(null);
    setRejectReason('');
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
      // Через 2 секунды перенаправляем на главную
      setTimeout(() => {
        navigate('/');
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
      handleCloseRejectDialog();
    }
  };

  const handleDelete = async () => {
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

  const filteredRequests = requests.filter((req) => {
    const matchesSearch =
      req.full_name.toLowerCase().includes(search.toLowerCase()) ||
      req.email.toLowerCase().includes(search.toLowerCase());
    return matchesSearch;
  });

  return (
    <Box>
      <PageHeader
        icon={<HowToRegIcon sx={{ fontSize: 32 }} />}
        title="Заявки на регистрацию"
        subtitle="Заявки пользователей на вступление в систему."
      />

      {/* Статистика */}
      <Grid container spacing={2} sx={{ mb: 3 }}>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                <PendingIcon color="warning" />
                <Typography variant="h6" sx={{ fontWeight: 600 }}>
                  {total}
                </Typography>
              </Box>
              <Typography variant="body2" color="text.secondary">
                Всего заявок
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                <Chip label="pending" size="small" color="warning" sx={{ textTransform: 'capitalize' }} />
              </Box>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {requests.filter((r) => r.status === 'pending').length}
              </Typography>
              <Typography variant="body2" color="text.secondary">
                Ожидают рассмотрения
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                <Chip label="approved" size="small" color="success" sx={{ textTransform: 'capitalize' }} />
              </Box>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {requests.filter((r) => r.status === 'approved').length}
              </Typography>
              <Typography variant="body2" color="text.secondary">
                Одобрено
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
        <Box sx={{ px: 2, py: 2, display: 'flex', gap: 2, flexWrap: 'wrap' }}>
          <TextField
            placeholder="Поиск по имени или email..."
            value={search}
            onChange={(e: React.ChangeEvent<HTMLInputElement>) => setSearch(e.target.value)}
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
            <Select
              value={statusFilter}
              label="Статус"
              onChange={(e: SelectChangeEvent) => setStatusFilter(e.target.value)}
            >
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
              {isLoading ? (
                <TableRow>
                  <TableCell colSpan={6} sx={{ textAlign: 'center', py: 4 }}>
                    <Typography variant="body1" color="text.secondary">
                      Загрузка...
                    </Typography>
                  </TableCell>
                </TableRow>
              ) : filteredRequests.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={6} sx={{ textAlign: 'center', py: 4 }}>
                    <Typography variant="body1" color="text.secondary">
                      Заявки не найдены
                    </Typography>
                  </TableCell>
                </TableRow>
              ) : (
                filteredRequests.map((request) => (
                  <TableRow key={request.id} hover>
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
                          {request.full_name.charAt(0).toUpperCase()}
                        </Box>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {request.full_name}
                        </Typography>
                      </Box>
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2">{request.email}</Typography>
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2" color="text.secondary">
                        {request.manager_email || '—'}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Chip
                        label={statusLabels[request.status]}
                        size="small"
                        color={statusColors[request.status]}
                        sx={{ textTransform: 'capitalize' }}
                      />
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2" color="text.secondary">
                        {request.created_at
                          ? new Date(request.created_at).toLocaleDateString('ru-RU')
                          : '—'}
                      </Typography>
                    </TableCell>
                    <TableCell align="right">
                      <IconButton size="small" onClick={() => handleOpenDialog(request)}>
                        <VisibilityIcon fontSize="small" />
                      </IconButton>
                      {request.status === 'pending' && (
                        <>
                          <IconButton
                            size="small"
                            color="success"
                            onClick={() => handleOpenRejectDialog(request)}
                            sx={{ mr: 0.5 }}
                          >
                            <CheckCircleIcon fontSize="small" />
                          </IconButton>
                          <IconButton
                            size="small"
                            color="error"
                            onClick={() => {
                              setSelectedRequest(request);
                              handleReject();
                            }}
                          >
                            <CancelIcon fontSize="small" />
                          </IconButton>
                        </>
                      )}
                      {request.status !== 'pending' && (
                        <IconButton
                          size="small"
                          color="error"
                          onClick={() => {
                            setSelectedRequest(request);
                            handleDelete();
                          }}
                        >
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

      {/* Диалог деталей заявки */}
      <Dialog open={openDialog} onClose={handleCloseDialog} maxWidth="sm" fullWidth>
        <DialogTitle>Детали заявки</DialogTitle>
        <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2, pt: 3 }}>
          {selectedRequest && (
            <>
              <TextField fullWidth label="ФИО" value={selectedRequest.full_name} InputProps={{ readOnly: true }} />
              <TextField fullWidth label="Email" value={selectedRequest.email} InputProps={{ readOnly: true }} />
              <TextField
                fullWidth
                label="Email руководителя"
                value={selectedRequest.manager_email || '—'}
                InputProps={{ readOnly: true }}
              />
              <TextField
                fullWidth
                label="Статус"
                value={statusLabels[selectedRequest.status]}
                InputProps={{ readOnly: true }}
              />
              {selectedRequest.rejected_reason && (
                <Alert severity="error">
                  Причина отклонения: {selectedRequest.rejected_reason}
                </Alert>
              )}
              <Typography variant="caption" color="text.secondary">
                Создана: {selectedRequest.created_at ? new Date(selectedRequest.created_at).toLocaleString('ru-RU') : '—'}
              </Typography>
              <Typography variant="caption" color="text.secondary">
                Обновлено: {selectedRequest.updated_at ? new Date(selectedRequest.updated_at).toLocaleString('ru-RU') : '—'}
              </Typography>
            </>
          )}
        </DialogContent>
        <DialogActions>
          <Button onClick={handleCloseDialog}>Закрыть</Button>
          {selectedRequest?.status === 'pending' && (
            <>
              <Button
                variant="outlined"
                color="error"
                onClick={() => {
                  handleCloseDialog();
                  handleOpenRejectDialog(selectedRequest);
                }}
                startIcon={<CancelIcon />}
              >
                Отклонить
              </Button>
              <Button
                variant="contained"
                color="success"
                onClick={handleApprove}
                disabled={isSubmitting}
                startIcon={isSubmitting ? undefined : <CheckCircleIcon />}
              >
                {isSubmitting ? 'Одобрение...' : 'Одобрить'}
              </Button>
            </>
          )}
        </DialogActions>
      </Dialog>

      {/* Диалог отклонения */}
      <Dialog open={openRejectDialog} onClose={handleCloseRejectDialog} maxWidth="sm" fullWidth>
        <DialogTitle>Отклонить заявку</DialogTitle>
        <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2, pt: 3 }}>
          <Typography variant="body2">
            Заявка: <strong>{selectedRequest?.full_name}</strong> ({selectedRequest?.email})
          </Typography>
          <TextField
            fullWidth
            label="Причина отклонения (необязательно)"
            multiline
            rows={3}
            value={rejectReason}
            onChange={(e: React.ChangeEvent<HTMLInputElement>) => setRejectReason(e.target.value)}
            placeholder="Укажите причину, по которой заявка была отклонена..."
          />
        </DialogContent>
        <DialogActions>
          <Button onClick={handleCloseRejectDialog}>Отмена</Button>
          <Button
            variant="contained"
            color="error"
            onClick={handleReject}
            disabled={isSubmitting}
            startIcon={isSubmitting ? undefined : <CancelIcon />}
          >
            {isSubmitting ? 'Отклонение...' : 'Отклонить заявку'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Диалог успешного одобрения */}
      <Dialog open={approveSuccess} onClose={() => setApproveSuccess(false)} maxWidth="sm" fullWidth>
        <DialogContent sx={{ textAlign: 'center', py: 4 }}>
          <CheckCircleIcon sx={{ fontSize: 64, color: 'success.main', mb: 2 }} />
          <Typography variant="h6" sx={{ mb: 1 }}>
            Заявка одобрена!
          </Typography>
          <Typography variant="body2" color="text.secondary">
            Выполняется автоматическая авторизация...
          </Typography>
        </DialogContent>
      </Dialog>
    </Box>
  );
}
