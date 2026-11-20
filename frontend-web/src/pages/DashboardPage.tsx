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
} from '@mui/material';
import {
  Assessment,
  Warning,
  CheckCircle,
  TrendingUp,
} from '@mui/icons-material';
import { mockInspections, mockViolations, inspectionStatusMap } from '@/mock/inspection';
import { complianceStats } from '@/mock/platform.ts';
import StatusBadge from '@/components/StatusBadge';
import { useNavigate } from 'react-router-dom';

const statCards = [
  {
    title: 'Всего инспекций',
    value: mockInspections.length,
    icon: <Assessment />,
    color: '#1976d2',
    delta: '+3 за месяц',
  },
  {
    title: 'В процессе',
    value: mockInspections.filter((i) => i.status === 'in_progress').length,
    icon: <TrendingUp />,
    color: '#f9a825',
    delta: 'Активные',
  },
  {
    title: 'Нарушения',
    value: mockViolations.filter((v) => v.status === 'open').length,
    icon: <Warning />,
    color: '#e53935',
    delta: 'Требуют внимания',
  },
  {
    title: 'Compliance',
    value: `${complianceStats.overall}%`,
    icon: <CheckCircle />,
    color: '#43a047',
    delta: 'Общий балл',
  },
];

export default function DashboardPage() {
  const navigate = useNavigate();

  return (
    <Box>
      <Typography variant="h5" sx={{ fontWeight: 600, mb: 3 }}>
        Дашборд
      </Typography>

      <Grid container spacing={3} sx={{ mb: 3 }}>
        {statCards.map((card) => (
          <Grid item xs={12} sm={6} md={3} key={card.title}>
            <Card
              sx={{
                height: '100%',
                background: `linear-gradient(135deg, white 0%, ${card.color}08 100%)`,
                borderRadius: 2,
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
                  {card.value}
                </Typography>
                <Typography variant="caption" color="text.secondary">
                  {card.delta}
                </Typography>
              </CardContent>
            </Card>
          </Grid>
        ))}
      </Grid>

      <Grid container spacing={3}>
        <Grid item xs={12} md={8}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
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
                    <TableCell>Название</TableCell>
                    <TableCell>Статус</TableCell>
                    <TableCell>Дата</TableCell>
                    <TableCell align="right">Балл</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {mockInspections.slice(0, 5).map((inspection) => (
                    <TableRow
                      key={inspection.id}
                      hover
                      onClick={() => navigate(`/inspections/${inspection.id}`)}
                      sx={{ cursor: 'pointer' }}
                    >
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {inspection.title}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <StatusBadge status={inspection.status} />
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2" color="text.secondary">
                          {new Date(inspection.scheduled_date).toLocaleDateString('ru-RU')}
                        </Typography>
                      </TableCell>
                      <TableCell align="right">
                        {inspection.score != null ? (
                          <Typography
                            variant="body2"
                            sx={{
                              fontWeight: 600,
                              color:
                                inspection.score >= 85
                                  ? 'success.main'
                                  : inspection.score >= 60
                                    ? 'warning.main'
                                    : 'error.main',
                            }}
                          >
                            {inspection.score}%
                          </Typography>
                        ) : (
                          <Typography variant="body2" color="text.disabled">
                            —
                          </Typography>
                        )}
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          </Paper>
        </Grid>

        <Grid item xs={12} md={4}>
          <Paper sx={{ borderRadius: 2, p: 2 }}>
            <Typography variant="h6" sx={{ fontWeight: 600, mb: 2 }}>
              Compliance по категориям
            </Typography>
            <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
              {complianceStats.byCategory.map((item) => (
                <Box key={item.name}>
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
                    <Typography variant="body2">{item.name}</Typography>
                    <Typography variant="body2" sx={{ fontWeight: 600 }}>
                      {item.score}%
                    </Typography>
                  </Box>
                  <LinearProgress
                    variant="determinate"
                    value={item.score}
                    sx={{
                      height: 8,
                      borderRadius: 4,
                      backgroundColor: '#e0e0e0',
                      '& .MuiLinearProgress-bar': {
                        backgroundColor:
                          item.score >= 85
                            ? '#43a047'
                            : item.score >= 60
                              ? '#f9a825'
                              : '#e53935',
                      },
                    }}
                  />
                </Box>
              ))}
            </Box>
          </Paper>
        </Grid>
      </Grid>
    </Box>
  );
}
