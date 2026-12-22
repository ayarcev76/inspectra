import { useState, useEffect, useCallback } from 'react';
import {
  Box,
  Typography,
  Paper,
  Button,
  Alert,
  CircularProgress,
  Grid,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  SelectChangeEvent,
  TextField,
  FormHelperText,
  FormControlLabel,
  Checkbox,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Snackbar,
} from '@mui/material';
import {
  ArrowBack as ArrowBackIcon,
  Add as AddIcon,
  SafetyCheck as SafetyCheckIcon,
} from '@mui/icons-material';
import { useNavigate } from 'react-router-dom';

import iconRepair from '@/assets/work-icons/icon-repair.jpg';
import iconFire from '@/assets/work-icons/icon-fire.jpg';
import iconHeight from '@/assets/work-icons/icon-height.jpg';
import iconGas from '@/assets/work-icons/icon-gas.png';
import iconEarth from '@/assets/work-icons/icon-earth.jpg';
import iconLifting from '@/assets/work-icons/icon-lifting.jpg';
import iconElectrical from '@/assets/work-icons/icon-electrical.jpg';

interface WorkTypeMeta {
  src: string;
  color: string;
  bg: string;
}

const WORK_TYPE_META: Record<string, WorkTypeMeta> = {
  repair: {
    src: iconRepair,
    color: '#1e88e5',
    bg: 'rgba(30, 136, 229, 0.12)',
  },
  hot_work: {
    src: iconFire,
    color: '#f57c00',
    bg: 'rgba(245, 124, 0, 0.12)',
  },
  work_at_height: {
    src: iconHeight,
    color: '#00897b',
    bg: 'rgba(0, 137, 123, 0.12)',
  },
  gas_dangerous: {
    src: iconGas,
    color: '#5e35b1',
    bg: 'rgba(94, 53, 177, 0.12)',
  },
  earth_work: {
    src: iconEarth,
    color: '#795548',
    bg: 'rgba(121, 85, 72, 0.12)',
  },
  lifting: {
    src: iconLifting,
    color: '#3949ab',
    bg: 'rgba(57, 73, 171, 0.12)',
  },
  electrical: {
    src: iconElectrical,
    color: '#ef6c00',
    bg: 'rgba(239, 108, 0, 0.12)',
  },
};
import { createInspection } from '@/api/inspections';
import { getContractors, createContractor } from '@/api/contractors';
import type { ContractorOrganization } from '@/types/contractor';
import { getDepartments, type EnterpriseItem, type DepartmentItem } from '@/api/organizations';
import { getChecklistTypes } from '@/api/checklistTypes';
import { getChecklists } from '@/api/checklists';
import type { Checklist, ChecklistTypeEntity } from '@/types/checklist';
import { authStore } from '@/stores/authStore';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';

// Виды работ, для которых обязательно оформляется наряд-допуск.
const WORK_PERMIT_LABELS: Record<string, string> = {
  repair: 'ремонтные работы',
  hot_work: 'огневые работы',
  gas_dangerous: 'газоопасные работы',
  work_at_height: 'работы на высоте',
  earth_work: 'земляные работы',
};

interface WorkPermitFormState {
  permitNumber: string;
  permitIssuedAt: string;
  isAbsent: boolean;
}

// Dangerous works = all types except workspace
const DANGEROUS_WORK_CODES = [
  'repair',
  'hot_work',
  'work_at_height',
  'gas_dangerous',
  'earth_work',
  'lifting',
  'electrical',
];

export default function InspectionCreatePage() {
  const navigate = useNavigate();
  const { user } = authStore();
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState(false);

  // Data lists
  const [enterprises, setEnterprises] = useState<EnterpriseItem[]>([]);
  const [departments, setDepartments] = useState<DepartmentItem[]>([]);
  const [checklistTypes, setChecklistTypes] = useState<ChecklistTypeEntity[]>([]);
  // Коды типов, для которых есть хотя бы один активный чек-лист (шаблон).
  const [availableChecklistTypes, setAvailableChecklistTypes] = useState<Set<string>>(new Set());
  const [unavailableNotice, setUnavailableNotice] = useState(false);
  const [contractors, setContractors] = useState<ContractorOrganization[]>([]);

  // Form state
  const [enterpriseId, setEnterpriseId] = useState<string>('');
  const [departmentId, setDepartmentId] = useState<string>('');
  const [selectedChecklistTypes, setSelectedChecklistTypes] = useState<string[]>([]);
  const [workplace, setWorkplace] = useState('');
  const [isContractorWork, setIsContractorWork] = useState(false);
  const [contractorId, setContractorId] = useState('');
  const [workPermits, setWorkPermits] = useState<Record<string, WorkPermitFormState>>({});
  const [contractorDialogOpen, setContractorDialogOpen] = useState(false);
  const [newContractorName, setNewContractorName] = useState('');
  const [newContractorInn, setNewContractorInn] = useState('');
  const [newContractorResponsible, setNewContractorResponsible] = useState('');
  const [newContractorPhone, setNewContractorPhone] = useState('');
  const [newContractorEmail, setNewContractorEmail] = useState('');
  const [creatingContractor, setCreatingContractor] = useState(false);

  const loadContractors = useCallback(async () => {
    try {
      const items = await getContractors(true);
      setContractors(items);
    } catch {
      // Список может быть недоступен — инспекцию можно создать и без него.
    }
  }, []);

  // Load data
  const loadLookups = useCallback(async (showLoading = true) => {
    try {
      if (showLoading) {
        setLoading(true);
        setError(null);
      }

      // Load enterprises
      try {
        const resp = await fetch('/api/v1/enterprises/', {
          headers: { Authorization: `Bearer ${authStore.getState().accessToken}` },
        });
        if (resp.ok) {
          const data = await resp.json();
          setEnterprises(Array.isArray(data) ? data : (data.items || []));
        }
      } catch {
        // Ignore
      }

      // Load checklist types
      try {
        const types = await getChecklistTypes();
        setChecklistTypes(types);
      } catch {
        // Ignore
      }

      // Load active checklists to know which types are available
      try {
        const checklists = await getChecklists({ limit: 100, is_active: true });
        setAvailableChecklistTypes(
          new Set(
            checklists
              .filter((cl: Checklist) => cl.is_active !== false)
              .map((cl: Checklist) => cl.type)
              .filter(Boolean)
          )
        );
      } catch {
        setAvailableChecklistTypes(new Set());
      }

      await loadContractors();
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка загрузки данных');
    } finally {
      if (showLoading) setLoading(false);
    }
  }, [loadContractors]);

  useEffect(() => {
    void loadLookups();
  }, [loadLookups]);

  useRefreshOnFocus(() => loadLookups(false));

  // Load departments when enterprise changes
  useEffect(() => {
    let cancelled = false;
    if (!enterpriseId) {
      if (!cancelled) setDepartments([]);
      return;
    }
    (async () => {
      try {
        const depts = await getDepartments(enterpriseId);
        if (!cancelled) setDepartments(depts);
      } catch {
        // Ignore
      }
    })();
    return () => { cancelled = true; };
  }, [enterpriseId]);

  const handleEnterpriseChange = (e: SelectChangeEvent) => {
    setEnterpriseId(e.target.value);
    setDepartmentId('');
  };

  const handleChecklistTypeChange = (code: string) => {
    const willSelect = !selectedChecklistTypes.includes(code);
    if (willSelect && !availableChecklistTypes.has(code)) {
      setUnavailableNotice(true);
      return;
    }
    setSelectedChecklistTypes((prev) =>
      prev.includes(code) ? prev.filter((c) => c !== code) : [...prev, code]
    );
    setWorkPermits((prev) => {
      if (!willSelect) {
        if (!(code in prev)) return prev;
        const next = { ...prev };
        delete next[code];
        return next;
      }
      if (!WORK_PERMIT_LABELS[code] || prev[code]) return prev;
      return {
        ...prev,
        [code]: { permitNumber: '', permitIssuedAt: '', isAbsent: false },
      };
    });
  };

  const updateWorkPermit = (
    code: string,
    patch: Partial<WorkPermitFormState>
  ) => {
    setWorkPermits((prev) => ({
      ...prev,
      [code]: {
        ...(prev[code] ?? {
          permitNumber: '',
          permitIssuedAt: '',
          isAbsent: false,
        }),
        ...patch,
      },
    }));
  };

  const togglePermitAbsent = (code: string, checked: boolean) => {
    if (checked) {
      updateWorkPermit(code, {
        isAbsent: true,
        permitNumber: 'Не представлен',
        permitIssuedAt: '',
      });
    } else {
      setWorkPermits((prev) => ({
        ...prev,
        [code]: {
          ...(prev[code] ?? {
            permitNumber: '',
            permitIssuedAt: '',
            isAbsent: false,
          }),
          isAbsent: false,
          permitNumber:
            prev[code]?.permitNumber === 'Не представлен'
              ? ''
              : (prev[code]?.permitNumber ?? ''),
        },
      }));
    }
  };

  const handleContractorSelect = (value: string) => {
    if (value === '__add__') {
      setNewContractorName('');
      setNewContractorInn('');
      setNewContractorResponsible('');
      setNewContractorPhone('');
      setNewContractorEmail('');
      setContractorDialogOpen(true);
      return;
    }
    setContractorId(value);
  };

  const handleAddContractor = async () => {
    const name = newContractorName.trim();
    if (!name) return;
    setCreatingContractor(true);
    try {
      const created = await createContractor({
        name,
        inn: newContractorInn.trim() || null,
        responsible_person: newContractorResponsible.trim() || null,
        phone: newContractorPhone.trim() || null,
        email: newContractorEmail.trim() || null,
      });
      await loadContractors();
      setContractorId(created.id);
      setContractorDialogOpen(false);
    } catch (err: unknown) {
      setError(
        err instanceof Error ? err.message : 'Ошибка добавления подрядной организации'
      );
    } finally {
      setCreatingContractor(false);
    }
  };

  const handleSubmit = async () => {
    setError(null);
    setSuccess(false);

    if (!enterpriseId) {
      setError('Выберите предприятие');
      return;
    }
    if (isContractorWork && !contractorId) {
      setError('Выберите подрядную организацию');
      return;
    }

    setSubmitting(true);
    try {
      const data = await createInspection({
        enterprise_id: enterpriseId,
        department_id: departmentId || undefined,
        checklist_types:
          selectedChecklistTypes.length > 0
            ? selectedChecklistTypes
            : ['workspace'],
        workplace: workplace || undefined,
        contractor_organization_id:
          isContractorWork && contractorId ? contractorId : undefined,
        work_permits: Object.entries(workPermits)
          .filter(([code]) => selectedChecklistTypes.includes(code))
          .map(([code, p]) => ({
            checklist_type_code: code,
            permit_number: p.isAbsent
              ? 'Не представлен'
              : p.permitNumber.trim() || null,
            permit_issued_at: p.isAbsent ? null : p.permitIssuedAt || null,
            is_absent: p.isAbsent,
          })),
      });
      setSuccess(true);
      setTimeout(() => {
        navigate(`/inspections/${data.id}`);
      }, 500);
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка создания инспекции');
    } finally {
      setSubmitting(false);
    }
  };

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  const currentInspectorName = user?.full_name || user?.email || '—';

  return (
    <Box>
      {/* Header */}
      <Box
        sx={{
          display: 'flex',
          alignItems: 'center',
          gap: 2,
          mb: 3,
          p: { xs: 2, md: 3 },
          borderRadius: 3,
          background: 'linear-gradient(135deg, #1565c0 0%, #1e88e5 50%, #42a5f5 100%)',
          color: '#fff',
          boxShadow: '0 8px 24px rgba(21, 101, 192, 0.30)',
        }}
      >
        <Box
          sx={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            width: 52,
            height: 52,
            borderRadius: 2,
            bgcolor: 'rgba(255,255,255,0.18)',
          }}
        >
          <SafetyCheckIcon sx={{ fontSize: 32 }} />
        </Box>
        <Box sx={{ flex: 1 }}>
          <Typography variant="h5" sx={{ fontWeight: 700, color: '#fff' }}>
            Новая инспекция
          </Typography>
          <Typography variant="body2" sx={{ color: 'rgba(255,255,255,0.85)' }}>
            Заполните данные о месте проведения работ и выберите их виды.
          </Typography>
        </Box>
        <Button
          startIcon={<ArrowBackIcon />}
          onClick={() => navigate('/inspections')}
          size="small"
          sx={{
            color: '#fff',
            borderColor: 'rgba(255,255,255,0.5)',
            '&:hover': { borderColor: '#fff', bgcolor: 'rgba(255,255,255,0.12)' },
          }}
          variant="outlined"
        >
          Назад
        </Button>
      </Box>

      {/* Alerts */}
      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}
      {success && (
        <Alert severity="success" sx={{ mb: 2 }}>
          Инспекция создана. Перенаправление...
        </Alert>
      )}

      <Paper
        sx={{
          borderRadius: 3,
          overflow: 'hidden',
          boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
        }}
      >
        <Box sx={{ p: { xs: 2, md: 4 } }}>
          <Grid container spacing={3}>
            {/* Inspector (readonly) */}
            <Grid item xs={12} md={6}>
              <TextField
                fullWidth
                label="Инспектор"
                value={currentInspectorName}
                InputProps={{ readOnly: true }}
                disabled
                helperText="Инспектор определяется автоматически из вашего аккаунта"
              />
            </Grid>

            {/* Enterprise */}
            <Grid item xs={12} md={6}>
              <FormControl fullWidth required>
                <InputLabel>Предприятие</InputLabel>
                <Select
                  value={enterpriseId}
                  label="Предприятие"
                  onChange={handleEnterpriseChange}
                  disabled={submitting}
                >
                  <MenuItem value="">Не выбрано</MenuItem>
                  {enterprises.map((ent) => (
                    <MenuItem key={ent.id} value={ent.id}>
                      {ent.name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>

            {/* Department */}
            <Grid item xs={12} md={6}>
              <FormControl fullWidth>
                <InputLabel>Подразделение</InputLabel>
                <Select
                  value={departmentId}
                  label="Подразделение"
                  onChange={(e) => setDepartmentId(e.target.value)}
                  disabled={submitting || !enterpriseId}
                >
                  <MenuItem value="">Не выбрано</MenuItem>
                  {departments.map((dept) => (
                    <MenuItem key={dept.id} value={dept.id}>
                      {dept.name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>

            {/* Workplace */}
            <Grid item xs={12} md={6}>
              <TextField
                fullWidth
                label="Место производства работ"
                value={workplace}
                onChange={(e) => setWorkplace(e.target.value)}
                placeholder="Например: Цех №2, линия 5"
                disabled={submitting}
                multiline
                maxRows={3}
              />
            </Grid>

            {/* Contractor organization */}
            <Grid item xs={12}>
              <Box
                sx={{
                  p: 2,
                  borderRadius: 2,
                  border: '1px solid #e0e0e0',
                  bgcolor: isContractorWork ? 'rgba(21, 101, 192, 0.04)' : '#fff',
                  transition: 'background-color 0.2s ease',
                }}
              >
                <FormControlLabel
                  control={
                    <Checkbox
                      checked={isContractorWork}
                      onChange={(e) => {
                        setIsContractorWork(e.target.checked);
                        if (!e.target.checked) setContractorId('');
                      }}
                      disabled={submitting}
                    />
                  }
                  label={
                    <Typography sx={{ fontWeight: 600 }}>
                      Работа выполняется подрядной организацией
                    </Typography>
                  }
                />
                {isContractorWork && (
                  <Box sx={{ mt: 1.5, maxWidth: 520 }}>
                    <FormControl fullWidth required>
                      <InputLabel>Подрядная организация</InputLabel>
                      <Select
                        value={contractorId}
                        label="Подрядная организация"
                        onChange={(e) => handleContractorSelect(e.target.value)}
                        disabled={submitting}
                      >
                        <MenuItem value="">Не выбрано</MenuItem>
                        {contractors.map((c) => (
                          <MenuItem key={c.id} value={c.id}>
                            {c.name}
                          </MenuItem>
                        ))}
                        <MenuItem
                          value="__add__"
                          sx={{ color: 'primary.main', fontWeight: 600 }}
                        >
                          + Добавить организацию в список
                        </MenuItem>
                      </Select>
                    </FormControl>
                  </Box>
                )}
              </Box>
            </Grid>

            {/* Dangerous works checklist types */}
            <Grid item xs={12}>
              <Typography variant="subtitle1" sx={{ mb: 0.5, fontWeight: 700 }}>
                Работы повышенной опасности
              </Typography>
              <FormHelperText sx={{ mb: 2, fontSize: '0.85rem' }}>
                Отметьте виды работ, которые будут проводиться. Если ничего не выбрано,
                будет создан один чек-лист «Рабочее место».
              </FormHelperText>
              <Box
                sx={{
                  display: 'grid',
                  gridTemplateColumns: {
                    xs: '1fr 1fr',
                    sm: 'repeat(3, 1fr)',
                    md: 'repeat(4, 1fr)',
                    lg: 'repeat(7, 1fr)',
                  },
                  gap: 1.5,
                }}
              >
                {checklistTypes
                  .filter((ct) => DANGEROUS_WORK_CODES.includes(ct.code))
                  .map((type) => {
                    const meta = WORK_TYPE_META[type.code];
                    const selected = selectedChecklistTypes.includes(type.code);
                    return (
                      <Box
                        key={type.code}
                        onClick={() => handleChecklistTypeChange(type.code)}
                        sx={{
                          display: 'flex',
                          flexDirection: 'column',
                          alignItems: 'center',
                          gap: 1,
                          p: 1.75,
                          borderRadius: 2.5,
                          cursor: 'pointer',
                          userSelect: 'none',
                          border: selected
                            ? `2px solid ${meta.color}`
                            : '1px solid #e0e0e0',
                          background: selected ? meta.bg : '#ffffff',
                          boxShadow: selected
                            ? `0 2px 12px ${meta.color}33`
                            : '0 1px 3px rgba(0,0,0,0.06)',
                          transition: 'transform 0.15s ease, box-shadow 0.2s ease',
                          '&:hover': {
                            transform: 'translateY(-3px)',
                            boxShadow:
                              selected
                                ? `0 6px 18px ${meta.color}40`
                                : `0 8px 20px ${meta.color}18`,
                          },
                        }}
                      >
                        <Box
                          sx={{
                            display: 'flex',
                            alignItems: 'center',
                            justifyContent: 'center',
                            width: 44,
                            height: 44,
                            p: 0.5,
                            borderRadius: 2,
                            bgcolor: 'rgba(0,0,0,0.03)',
                            transition: 'background-color 0.15s ease',
                          }}
                        >
                          <Box
                            component="img"
                            src={meta.src}
                            alt={type.name}
                            sx={{
                              width: '100%',
                              height: '100%',
                              objectFit: 'contain',
                              filter: selected ? 'none' : 'grayscale(20%)',
                              opacity: selected ? 1 : 0.85,
                              transition: 'filter 0.15s ease, opacity 0.15s ease',
                            }}
                          />
                        </Box>
                        <Typography
                          variant="body2"
                          sx={{
                            textAlign: 'center',
                            fontWeight: 600,
                            color: selected ? meta.color : '#424242',
                            lineHeight: 1.15,
                          }}
                        >
                          {type.name}
                        </Typography>
                      </Box>
                    );
                  })}
              </Box>
            </Grid>

            {/* Наряды-допуски по выбранным видам работ */}
            {selectedChecklistTypes.filter((code) => WORK_PERMIT_LABELS[code])
              .length > 0 && (
              <Grid item xs={12}>
                <Typography variant="subtitle1" sx={{ mb: 1, fontWeight: 700 }}>
                  Наряды-допуски
                </Typography>
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  {selectedChecklistTypes
                    .filter((code) => WORK_PERMIT_LABELS[code])
                    .map((code) => {
                      const permit = workPermits[code] ?? {
                        permitNumber: '',
                        permitIssuedAt: '',
                        isAbsent: false,
                      };
                      return (
                        <Alert
                          key={code}
                          severity={permit.isAbsent ? 'warning' : 'info'}
                          icon={false}
                          sx={{
                            borderRadius: 2,
                            border: '1px solid',
                            borderColor: permit.isAbsent ? '#f0d9a0' : '#cfe3f7',
                            alignItems: 'flex-start',
                          }}
                        >
                          <Typography
                            variant="body2"
                            sx={{ fontWeight: 700, mb: 1.5 }}
                          >
                            Проверьте наличие на рабочем месте наряда-допуска на{' '}
                            {WORK_PERMIT_LABELS[code]}
                          </Typography>
                          <Grid container spacing={2} alignItems="center">
                            <Grid item xs={12} md={4}>
                              <TextField
                                fullWidth
                                size="small"
                                label="Номер наряда-допуска"
                                value={
                                  permit.isAbsent
                                    ? 'Не представлен'
                                    : permit.permitNumber
                                }
                                onChange={(e) =>
                                  updateWorkPermit(code, {
                                    permitNumber: e.target.value,
                                  })
                                }
                                disabled={permit.isAbsent || submitting}
                                InputProps={{
                                  readOnly: permit.isAbsent,
                                }}
                              />
                            </Grid>
                            <Grid item xs={12} md={4}>
                              <TextField
                                fullWidth
                                size="small"
                                label="Дата выдачи"
                                type="date"
                                value={permit.isAbsent ? '' : permit.permitIssuedAt}
                                onChange={(e) =>
                                  updateWorkPermit(code, {
                                    permitIssuedAt: e.target.value,
                                  })
                                }
                                disabled={permit.isAbsent || submitting}
                                InputLabelProps={{ shrink: true }}
                              />
                            </Grid>
                            <Grid item xs={12} md={4}>
                              <FormControlLabel
                                control={
                                  <Checkbox
                                    checked={permit.isAbsent}
                                    onChange={(e) =>
                                      togglePermitAbsent(code, e.target.checked)
                                    }
                                    disabled={submitting}
                                  />
                                }
                                label="Наряд-допуск отсутствует"
                              />
                            </Grid>
                          </Grid>
                        </Alert>
                      );
                    })}
                </Box>
              </Grid>
            )}
          </Grid>

          {/* Actions */}
          <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 1.5, mt: 3 }}>
            <Button
              variant="outlined"
              onClick={() => navigate('/inspections')}
              disabled={submitting}
              sx={{ px: 3, borderRadius: 2 }}
            >
              Отмена
            </Button>
            <Button
              variant="contained"
              startIcon={submitting ? <CircularProgress size={20} /> : <AddIcon />}
              onClick={handleSubmit}
              disabled={submitting}
              sx={{
                px: 3,
                py: 1,
                borderRadius: 2,
                background: 'linear-gradient(135deg, #1e88e5 0%, #1565c0 100%)',
                boxShadow: '0 6px 16px rgba(21, 101, 192, 0.30)',
                '&:hover': {
                  background: 'linear-gradient(135deg, #42a5f5 0%, #1e88e5 100%)',
                  boxShadow: '0 8px 20px rgba(21, 101, 192, 0.40)',
                },
              }}
            >
              {submitting ? 'Создание...' : 'Создать инспекцию'}
            </Button>
          </Box>
        </Box>
      </Paper>

      <Snackbar
        open={unavailableNotice}
        autoHideDuration={2500}
        onClose={() => setUnavailableNotice(false)}
        message="Будет доступно позже"
        anchorOrigin={{ vertical: 'bottom', horizontal: 'center' }}
      />

      <Dialog
        open={contractorDialogOpen}
        onClose={() => !creatingContractor && setContractorDialogOpen(false)}
        maxWidth="sm"
        fullWidth
        PaperProps={{ sx: { minHeight: 560 } }}
      >
        <DialogTitle>Новая подрядная организация</DialogTitle>
        <DialogContent>
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}>
            <TextField
              label="Наименование организации"
              fullWidth
              required
              autoFocus
              value={newContractorName}
              onChange={(e) => setNewContractorName(e.target.value)}
              disabled={creatingContractor}
            />
            <TextField
              label="ИНН"
              fullWidth
              value={newContractorInn}
              onChange={(e) => setNewContractorInn(e.target.value)}
              disabled={creatingContractor}
            />
            <TextField
              label="Ответственный руководитель"
              fullWidth
              value={newContractorResponsible}
              onChange={(e) => setNewContractorResponsible(e.target.value)}
              disabled={creatingContractor}
            />
            <TextField
              label="Телефон"
              fullWidth
              value={newContractorPhone}
              onChange={(e) => setNewContractorPhone(e.target.value)}
              disabled={creatingContractor}
            />
            <TextField
              label="Электронная почта"
              type="email"
              fullWidth
              value={newContractorEmail}
              onChange={(e) => setNewContractorEmail(e.target.value)}
              disabled={creatingContractor}
            />
          </Box>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2 }}>
          <Button
            onClick={() => setContractorDialogOpen(false)}
            disabled={creatingContractor}
          >
            Отмена
          </Button>
          <Button
            variant="contained"
            onClick={handleAddContractor}
            disabled={creatingContractor || !newContractorName.trim()}
          >
            {creatingContractor ? 'Добавление...' : 'Добавить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
