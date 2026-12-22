import { useEffect, useMemo, useState } from 'react';
import { useDashboard } from '@/hooks/useDashboard';
import {
  Grid,
  Paper,
  Typography,
  Box,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  LinearProgress,
  Chip,
  Card,
  CardContent,
  Divider,
  CircularProgress,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  TextField,
  Button,
  type SelectChangeEvent,
} from '@mui/material';
import {
  Assessment,
  Warning,
  CheckCircle,
  TrendingUp,
  Dashboard as DashboardIcon,
} from '@mui/icons-material';
import StatusBadge from '@/components/StatusBadge';
import PageHeader from '@/components/PageHeader';
import { useNavigate } from 'react-router-dom';
import type { DashboardFilters } from '@/api/reports';
import {
  getDepartments,
  getEnterprisesList,
  type DepartmentItem,
  type EnterpriseItem,
} from '@/api/organizations';
import { authStore } from '@/stores/authStore';

type PeriodMode = 'all' | 'year' | 'month' | 'week' | 'date' | 'custom';

const PERIOD_OPTIONS: Array<{ value: PeriodMode; label: string }> = [
  { value: 'all', label: 'За всё время' },
  { value: 'year', label: 'Год' },
  { value: 'month', label: 'Месяц' },
  { value: 'week', label: 'Неделя' },
  { value: 'date', label: 'Дата' },
  { value: 'custom', label: 'Произвольный период' },
];

const MONTHS = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];

function pad2(value: number): string {
  return String(value).padStart(2, '0');
}

function toDateInput(date: Date): string {
  return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())}`;
}

function parseDateInput(value: string): Date | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  if (!match) return null;
  const date = new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]));
  return Number.isNaN(date.getTime()) ? null : date;
}

function getWeekRange(value: string): { from: string; to: string } | null {
  const date = parseDateInput(value);
  if (!date) return null;
  const offset = (date.getDay() + 6) % 7;
  const monday = new Date(date);
  monday.setDate(date.getDate() - offset);
  const sunday = new Date(monday);
  sunday.setDate(monday.getDate() + 6);
  return { from: toDateInput(monday), to: toDateInput(sunday) };
}

function formatDisplayDate(value?: string): string {
  if (!value) return '';
  const parts = value.split('-');
  return parts.length === 3 ? `${parts[2]}.${parts[1]}.${parts[0]}` : value;
}

const statCards = [
  {
    title: 'Всего инспекций',
    key: 'totalInspections' as const,
    icon: <Assessment />,
    color: '#1976d2',
    delta: 'За всё время',
  },
  {
    title: 'В процессе',
    key: 'inProgress' as const,
    icon: <TrendingUp />,
    color: '#f9a825',
    delta: 'Активные',
  },
  {
    title: 'Завершены',
    key: 'completed' as const,
    icon: <CheckCircle />,
    color: '#43a047',
    delta: 'Успешные',
  },
  {
    title: 'Нарушения',
    key: 'violations' as const,
    icon: <Warning />,
    color: '#e53935',
    delta: 'Требуют внимания',
  },
];

export default function DashboardPage() {
  const navigate = useNavigate();
  const { user } = authStore();
  const now = new Date();
  const isAdmin = Boolean(user?.roles?.includes('admin'));

  const defaultEnterpriseId = useMemo(() => {
    if (!user || user.roles?.includes('admin')) return 'all';
    const fixedEnterpriseIds = new Set(
      (user.user_roles || [])
        .filter(
          (role) =>
            (role.scope_level === 'enterprise' ||
              role.scope_level === 'department') &&
            role.enterprise_id
        )
        .map((role) => role.enterprise_id as string)
    );
    if (fixedEnterpriseIds.size === 1) {
      return Array.from(fixedEnterpriseIds)[0];
    }
    return 'all';
  }, [user]);

  const [enterprises, setEnterprises] = useState<EnterpriseItem[]>([]);
  const [departments, setDepartments] = useState<DepartmentItem[]>([]);
  const [enterpriseId, setEnterpriseId] = useState('all');
  const [departmentId, setDepartmentId] = useState('all');
  const [periodMode, setPeriodMode] = useState<PeriodMode>('all');
  const [year, setYear] = useState(now.getFullYear());
  const [month, setMonth] = useState(now.getMonth() + 1);
  const [weekDate, setWeekDate] = useState(toDateInput(now));
  const [exactDate, setExactDate] = useState(toDateInput(now));
  const [dateFrom, setDateFrom] = useState(
    toDateInput(new Date(now.getFullYear(), now.getMonth(), 1))
  );
  const [dateTo, setDateTo] = useState(toDateInput(now));

  const yearOptions = useMemo(() => {
    const current = new Date().getFullYear();
    return Array.from({ length: 7 }, (_, i) => current - 5 + i);
  }, []);

  useEffect(() => {
    let cancelled = false;
    getEnterprisesList()
      .then((items) => {
        if (cancelled) return;
        setEnterprises(items);
        const forcedEnterpriseId =
          defaultEnterpriseId !== 'all'
            ? defaultEnterpriseId
            : !isAdmin && items.length === 1
              ? items[0].id
              : 'all';
        if (
          forcedEnterpriseId !== 'all' &&
          items.some((item) => item.id === forcedEnterpriseId)
        ) {
          setEnterpriseId((prev) =>
            prev === 'all' ? forcedEnterpriseId : prev
          );
        }
      })
      .catch(() => {
        // Справочник недоступен — фильтр по предприятию останется пустым.
      });
    return () => {
      cancelled = true;
    };
  }, [defaultEnterpriseId, isAdmin]);

  const lockedEnterpriseId = useMemo(() => {
    if (defaultEnterpriseId !== 'all') return defaultEnterpriseId;
    if (!isAdmin && enterprises.length === 1) return enterprises[0].id;
    return 'all';
  }, [defaultEnterpriseId, isAdmin, enterprises]);

  const enterpriseLocked = lockedEnterpriseId !== 'all';

  useEffect(() => {
    let cancelled = false;
    if (enterpriseId === 'all') {
      setDepartments([]);
      return;
    }
    getDepartments(enterpriseId)
      .then((items) => {
        if (!cancelled) setDepartments(items);
      })
      .catch(() => {
        if (!cancelled) setDepartments([]);
      });
    return () => {
      cancelled = true;
    };
  }, [enterpriseId]);

  const dateRange = useMemo<{
    date_from?: string;
    date_to?: string;
    rangeError: string | null;
  }>(() => {
    switch (periodMode) {
      case 'year':
        return {
          date_from: `${year}-01-01`,
          date_to: `${year}-12-31`,
          rangeError: null,
        };
      case 'month': {
        const lastDay = new Date(year, month, 0).getDate();
        return {
          date_from: `${year}-${pad2(month)}-01`,
          date_to: `${year}-${pad2(month)}-${pad2(lastDay)}`,
          rangeError: null,
        };
      }
      case 'week': {
        const range = getWeekRange(weekDate);
        return {
          date_from: range?.from,
          date_to: range?.to,
          rangeError: null,
        };
      }
      case 'date':
        return {
          date_from: exactDate || undefined,
          date_to: exactDate || undefined,
          rangeError: null,
        };
      case 'custom': {
        if (dateFrom && dateTo && dateFrom > dateTo) {
          return {
            date_from: undefined,
            date_to: undefined,
            rangeError: 'Дата начала не может быть позже даты окончания',
          };
        }
        return {
          date_from: dateFrom || undefined,
          date_to: dateTo || undefined,
          rangeError: null,
        };
      }
      default:
        return { date_from: undefined, date_to: undefined, rangeError: null };
    }
  }, [periodMode, year, month, weekDate, exactDate, dateFrom, dateTo]);

  const filters = useMemo<DashboardFilters>(
    () => ({
      ...(enterpriseId !== 'all' ? { enterprise_id: enterpriseId } : {}),
      ...(departmentId !== 'all' ? { department_id: departmentId } : {}),
      ...(dateRange.date_from ? { date_from: dateRange.date_from } : {}),
      ...(dateRange.date_to ? { date_to: dateRange.date_to } : {}),
    }),
    [enterpriseId, departmentId, dateRange.date_from, dateRange.date_to]
  );

  const { data: stats, isLoading, error } = useDashboard(filters);

  const handleEnterpriseChange = (e: SelectChangeEvent) => {
    setEnterpriseId(e.target.value);
    setDepartmentId('all');
  };

  const handleResetFilters = () => {
    setEnterpriseId(lockedEnterpriseId);
    setDepartmentId('all');
    setPeriodMode('all');
    setYear(now.getFullYear());
    setMonth(now.getMonth() + 1);
    setWeekDate(toDateInput(now));
    setExactDate(toDateInput(now));
    setDateFrom(toDateInput(new Date(now.getFullYear(), now.getMonth(), 1)));
    setDateTo(toDateInput(now));
  };

  const hasActiveFilters =
    enterpriseId !== lockedEnterpriseId ||
    departmentId !== 'all' ||
    periodMode !== 'all' ||
    Boolean(dateRange.date_from) ||
    Boolean(dateRange.date_to);

  const rangeLabel =
    dateRange.date_from || dateRange.date_to
      ? [
          dateRange.date_from ? `с ${formatDisplayDate(dateRange.date_from)}` : '',
          dateRange.date_to ? `по ${formatDisplayDate(dateRange.date_to)}` : '',
        ]
          .filter(Boolean)
          .join(' ')
      : '';

  const recentInspections = stats ? stats.recentInspections.slice(0, 10) : [];
  const allContractorRatings = stats ? stats.contractorRatings : [];
  const contractorRatings = allContractorRatings.slice(0, 10);

  return (
    <Box>
      <PageHeader
        icon={<DashboardIcon sx={{ fontSize: 32 }} />}
        title="Дашборд"
        subtitle="Сводка по инспекциям и состоянию производственной безопасности."
      />

      <Paper
        sx={{
          mb: 3,
          p: 2,
          borderRadius: 3,
          boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
        }}
      >
        <Grid container spacing={2} alignItems="center">
          <Grid item xs={12} sm={6} md={3}>
            <FormControl fullWidth size="small" disabled={enterpriseLocked}>
              <InputLabel id="dashboard-enterprise-label">Предприятие</InputLabel>
              <Select
                labelId="dashboard-enterprise-label"
                label="Предприятие"
                value={enterpriseId}
                onChange={handleEnterpriseChange}
              >
                {!enterpriseLocked && (
                  <MenuItem value="all">Все предприятия</MenuItem>
                )}
                {enterprises.map((ent) => (
                  <MenuItem key={ent.id} value={ent.id}>
                    {ent.name}
                  </MenuItem>
                ))}
              </Select>
            </FormControl>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <FormControl fullWidth size="small" disabled={enterpriseId === 'all'}>
              <InputLabel id="dashboard-department-label">Подразделение</InputLabel>
              <Select
                labelId="dashboard-department-label"
                label="Подразделение"
                value={departmentId}
                onChange={(e) => setDepartmentId(e.target.value)}
              >
                <MenuItem value="all">Все подразделения</MenuItem>
                {departments.map((dept) => (
                  <MenuItem key={dept.id} value={dept.id}>
                    {dept.name}
                  </MenuItem>
                ))}
              </Select>
            </FormControl>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <FormControl fullWidth size="small">
              <InputLabel id="dashboard-period-label">Период</InputLabel>
              <Select
                labelId="dashboard-period-label"
                label="Период"
                value={periodMode}
                onChange={(e) => setPeriodMode(e.target.value as PeriodMode)}
              >
                {PERIOD_OPTIONS.map((option) => (
                  <MenuItem key={option.value} value={option.value}>
                    {option.label}
                  </MenuItem>
                ))}
              </Select>
            </FormControl>
          </Grid>

          {periodMode === 'year' && (
            <Grid item xs={12} sm={6} md={3}>
              <FormControl fullWidth size="small">
                <InputLabel id="dashboard-year-label">Год</InputLabel>
                <Select
                  labelId="dashboard-year-label"
                  label="Год"
                  value={year}
                  onChange={(e) => setYear(Number(e.target.value))}
                >
                  {yearOptions.map((y) => (
                    <MenuItem key={y} value={y}>
                      {y}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>
          )}

          {periodMode === 'month' && (
            <Grid item xs={12} sm={6} md={3}>
              <Box sx={{ display: 'flex', gap: 1 }}>
                <FormControl fullWidth size="small">
                  <InputLabel id="dashboard-month-label">Месяц</InputLabel>
                  <Select
                    labelId="dashboard-month-label"
                    label="Месяц"
                    value={month}
                    onChange={(e) => setMonth(Number(e.target.value))}
                  >
                    {MONTHS.map((name, idx) => (
                      <MenuItem key={name} value={idx + 1}>
                        {name}
                      </MenuItem>
                    ))}
                  </Select>
                </FormControl>
                <FormControl fullWidth size="small">
                  <InputLabel id="dashboard-month-year-label">Год</InputLabel>
                  <Select
                    labelId="dashboard-month-year-label"
                    label="Год"
                    value={year}
                    onChange={(e) => setYear(Number(e.target.value))}
                  >
                    {yearOptions.map((y) => (
                      <MenuItem key={y} value={y}>
                        {y}
                      </MenuItem>
                    ))}
                  </Select>
                </FormControl>
              </Box>
            </Grid>
          )}

          {periodMode === 'week' && (
            <Grid item xs={12} sm={6} md={3}>
              <TextField
                fullWidth
                size="small"
                type="date"
                label="Дата в неделе"
                value={weekDate}
                onChange={(e) => setWeekDate(e.target.value)}
                InputLabelProps={{ shrink: true }}
              />
            </Grid>
          )}

          {periodMode === 'date' && (
            <Grid item xs={12} sm={6} md={3}>
              <TextField
                fullWidth
                size="small"
                type="date"
                label="Дата"
                value={exactDate}
                onChange={(e) => setExactDate(e.target.value)}
                InputLabelProps={{ shrink: true }}
              />
            </Grid>
          )}

          {periodMode === 'custom' && (
            <Grid item xs={12} sm={6} md={6}>
              <Box
                sx={{
                  display: 'flex',
                  flexDirection: { xs: 'column', sm: 'row' },
                  gap: 1,
                }}
              >
                <TextField
                  fullWidth
                  size="small"
                  type="date"
                  label="С"
                  value={dateFrom}
                  onChange={(e) => setDateFrom(e.target.value)}
                  InputLabelProps={{ shrink: true }}
                />
                <TextField
                  fullWidth
                  size="small"
                  type="date"
                  label="По"
                  value={dateTo}
                  onChange={(e) => setDateTo(e.target.value)}
                  InputLabelProps={{ shrink: true }}
                />
              </Box>
            </Grid>
          )}

          {hasActiveFilters && (
            <Grid item xs="auto">
              <Button size="small" onClick={handleResetFilters}>
                Сбросить
              </Button>
            </Grid>
          )}
        </Grid>

        {dateRange.rangeError ? (
          <Typography variant="caption" color="error" sx={{ display: 'block', mt: 1.5 }}>
            {dateRange.rangeError}
          </Typography>
        ) : rangeLabel ? (
          <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 1.5 }}>
            Период: {rangeLabel}
          </Typography>
        ) : null}
      </Paper>

      {isLoading && (
        <Box sx={{ display: 'flex', justifyContent: 'center', mb: 3 }}>
          <CircularProgress />
        </Box>
      )}

      {error && (
        <Typography variant="body2" color="error">
          Ошибка загрузки дашборда
        </Typography>
      )}

      {!isLoading && stats && (
        <>
          <Grid container spacing={3} sx={{ mb: 3 }}>
            {statCards.map((card) => (
              <Grid item xs={12} sm={6} md={3} key={card.title}>
                <Card
                  sx={{
                    height: '100%',
                    background: `linear-gradient(135deg, white 0%, ${card.color}08 100%)`,
                    borderRadius: 3,
                    boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
                  }}
                >
                  <CardContent>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mb: 1 }}>
                      <Box
                        sx={{
                          width: 40,
                          height: 40,
                          borderRadius: 1,
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          backgroundColor: `${card.color}20`,
                          color: card.color,
                        }}
                      >
                        {card.icon}
                      </Box>
                      <Typography variant="body2" color="text.secondary">
                        {card.title}
                      </Typography>
                    </Box>
                    <Typography variant="h4" sx={{ fontWeight: 700, mb: 0.5 }}>
                      {(card.key as string) === 'complianceScore'
                        ? `${(stats as any).complianceScore}%`
                        : stats[card.key]}
                    </Typography>
                    <Typography variant="caption" color="text.secondary">
                      {card.key === 'totalInspections' && rangeLabel
                        ? 'За выбранный период'
                        : card.delta}
                    </Typography>
                  </CardContent>
                </Card>
              </Grid>
            ))}
          </Grid>

          <Grid container spacing={3}>
            <Grid item xs={12} md={8}>
              <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
                <Box sx={{ px: 2, py: 2, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                  <Typography variant="h6" sx={{ fontWeight: 600 }}>
                    Последние инспекции
                  </Typography>
                  <Chip
                    label="Все инспекции"
                    size="small"
                    clickable
                    onClick={() => navigate('/inspections')}
                    sx={{ cursor: 'pointer' }}
                  />
                </Box>
                <Divider />
                <TableContainer>
                  <Table size="small">
                    <TableHead>
                      <TableRow>
                        <TableCell>Номер</TableCell>
                        <TableCell>Дата</TableCell>
                        <TableCell>Статус</TableCell>
                        <TableCell align="right">Оценка</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {recentInspections.map((inspection) => (
                        <TableRow
                          key={inspection.id}
                          hover
                          onClick={() => navigate(`/inspections/${inspection.id}`)}
                          sx={{ cursor: 'pointer' }}
                        >
                          <TableCell>
                            <Typography variant="body2" sx={{ fontWeight: 500, fontFamily: 'monospace' }}>
                              {(inspection as any).inspection_no || '—'}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <Typography variant="body2" color="text.secondary">
                              {inspection.created_at
                                ? new Date(inspection.created_at).toLocaleDateString('ru-RU')
                                : '—'}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <StatusBadge status={inspection.status} />
                          </TableCell>
                          <TableCell align="right">
                            {(inspection as any).score != null ? (
                              <Typography
                                variant="body2"
                                sx={{
                                  fontWeight: 600,
                                  color:
                                    (inspection as any).score >= 85
                                      ? 'success.main'
                                      : (inspection as any).score >= 60
                                        ? 'warning.main'
                                        : 'error.main',
                                }}
                              >
                                {(inspection as any).score}%
                              </Typography>
                            ) : (
                              <Typography variant="body2" color="text.disabled">
                                —
                              </Typography>
                            )}
                          </TableCell>
                        </TableRow>
                      ))}
                      {recentInspections.length === 0 && (
                        <TableRow>
                          <TableCell colSpan={4} align="center">
                            <Typography variant="body2" color="text.secondary">
                              Нет данных
                            </Typography>
                          </TableCell>
                        </TableRow>
                      )}
                    </TableBody>
                  </Table>
                </TableContainer>
              </Paper>
            </Grid>

            <Grid item xs={12} md={4}>
              <Paper sx={{ borderRadius: 3, p: 2, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
                <Typography variant="h6" sx={{ fontWeight: 600, mb: 2 }}>
                  Статус инспекций
                </Typography>
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  {[
                    { label: 'Черновик', key: 'draft', color: '#9e9e9e' },
                    { label: 'В процессе', key: 'in_progress', color: '#f9a825' },
                    { label: 'Завершена', key: 'completed', color: '#43a047' },
                  ].map((item) => {
                    const count = stats.statusCounts[item.key] ?? 0;
                    const totalByStatus = Object.values(stats.statusCounts).reduce(
                      (sum, value) => sum + value,
                      0
                    );
                    const percentage = totalByStatus > 0
                      ? Math.round((count / totalByStatus) * 100)
                      : 0;
                    return (
                      <Box key={item.key}>
                        <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
                          <Typography variant="body2">{item.label}</Typography>
                          <Typography variant="body2" sx={{ fontWeight: 600 }}>
                            {count} ({percentage}%)
                          </Typography>
                        </Box>
                        <LinearProgress
                          variant="determinate"
                          value={percentage}
                          sx={{
                            height: 8,
                            borderRadius: 4,
                            backgroundColor: '#e0e0e0',
                            '& .MuiLinearProgress-bar': {
                              backgroundColor: item.color,
                            },
                          }}
                        />
                      </Box>
                    );
                  })}
                </Box>
              </Paper>
            </Grid>
          </Grid>

          <Paper
            sx={{
              mt: 3,
              borderRadius: 3,
              overflow: 'hidden',
              boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
            }}
          >
            <Box sx={{ px: 2.5, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Рейтинг подрядных организаций
              </Typography>
              <Typography variant="caption" color="text.secondary">
                Рейтинг = количество инспекций подрядчика / количество нарушений × 100%
                {allContractorRatings.length > 10
                  ? ` · Показаны первые 10 из ${allContractorRatings.length}`
                  : ''}
              </Typography>
            </Box>
            <Divider />
            <TableContainer>
              <Table size="small">
                <TableHead>
                  <TableRow>
                    <TableCell>Подрядная организация</TableCell>
                    <TableCell align="right">Инспекций</TableCell>
                    <TableCell align="right">Нарушений</TableCell>
                    <TableCell align="right">Рейтинг</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {contractorRatings.map((contractor) => (
                    <TableRow key={contractor.id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {contractor.name}
                        </Typography>
                      </TableCell>
                      <TableCell align="right">{contractor.inspections_count}</TableCell>
                      <TableCell align="right">{contractor.violations_count}</TableCell>
                      <TableCell align="right">
                        <Typography
                          variant="body2"
                          sx={{
                            fontWeight: 700,
                            color:
                              contractor.rating >= 100
                                ? 'success.main'
                                : contractor.rating >= 50
                                  ? 'warning.main'
                                  : 'error.main',
                          }}
                        >
                          {Number.isInteger(contractor.rating)
                            ? contractor.rating
                            : contractor.rating.toFixed(1)}
                          %
                        </Typography>
                      </TableCell>
                    </TableRow>
                  ))}
                  {contractorRatings.length === 0 && (
                    <TableRow>
                      <TableCell colSpan={4} align="center">
                        <Typography variant="body2" color="text.secondary">
                          Нет данных по подрядным организациям
                        </Typography>
                      </TableCell>
                    </TableRow>
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          </Paper>
        </>
      )}
    </Box>
  );
}
