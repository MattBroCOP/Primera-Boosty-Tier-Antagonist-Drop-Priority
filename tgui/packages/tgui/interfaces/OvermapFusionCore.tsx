import {
  Box,
  Button,
  Collapsible,
  LabeledList,
  NoticeBox,
  NumberInput,
  ProgressBar,
  Section,
  Slider,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  cruisePhaseLabels,
  type CruiseTelemetry,
  type StealthTelemetry,
  stealthStatusLabel,
  weaponStatusLabels,
} from './SpaceNavigation/types';

type SystemTelemetry = {
  status?: string;
  watts: number | null;
  requested: number | null;
  effect?: number | null;
};

type Data = {
  missing?: BooleanLike;
  quiet_phase?: 'entering' | 'quiet' | 'recovering';
  quiet_available?: BooleanLike;
  quiet_seconds?: number;
  electric?: BooleanLike;
  leaking?: BooleanLike;
  active: BooleanLike;
  tripped: BooleanLike;
  overdrive: BooleanLike;
  interlock: BooleanLike;
  auto: BooleanLike;
  level: number;
  max_level: number;
  target: number;
  output: number;
  thermal_status: string;
  cruise?: CruiseTelemetry;
  drive_heat_watts?: number;
  applied_drive?: number | null;
  thrust_block_reason: string | null;
  temperature: number;
  working_temperature: number;
  warning_temperature: number;
  trip_temperature: number;
  restart_temperature: number;
  damage_temperature: number;
  critical_temperature: number;
  meltdown_seconds?: number | null;
  chamber_heat: number;
  coolant_heat?: number;
  coolant_status?: string;
  power: number;
  fuel_flow: number;
  injection_limit: number;
  injection_max: number;
  grid: BooleanLike;
  batteries: {
    charge: number;
    stored_kj?: number;
    input: number;
    output?: number;
    fault?: BooleanLike;
  }[];
  ship_systems?: {
    available: number | null;
    engine: SystemTelemetry;
    nozzles: { name: string; status: string; thrust: number }[];
    shield: SystemTelemetry;
    weapon: SystemTelemetry;
    passive_radar: SystemTelemetry;
    active_radar: SystemTelemetry;
    stealth: StealthTelemetry;
    weapons: {
      name: string;
      status: keyof typeof weaponStatusLabels | 'quiet';
    }[];
  } | null;
  exhaust_pressure: number;
  room_temperature: number | null;
  radiation: number;
  fuel: { name: string; amount: number; capacity: number; unit?: string }[];
  /** Installation-specific names for the fuel injector and the outlet line. */
  fuel_label?: string;
  exhaust_label?: string;
};

export const OvermapFusionCore = () => {
  const { data } = useBackend<Data>();
  if (data.missing) {
    return (
      <Window width={560} height={data.quiet_phase ? 200 : 140}>
        <Window.Content>
          <NoticeBox>Термоядерное ядро корабля не найдено</NoticeBox>
          {!!data.quiet_phase && <QuietRunning />}
        </Window.Content>
      </Window>
    );
  }
  return (
    <Window width={720} height={600}>
      <Window.Content scrollable>
        <Stack>
          <Stack.Item grow>
            <Reaction />
            <Safety />
          </Stack.Item>
          <Stack.Item width="300px">
            <QuietRunning />
            <Grid />
            <Circuits />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

function QuietRunning() {
  const { act, data } = useBackend<Data>();
  const phase = data.quiet_phase;
  const enabled = phase === 'entering' || phase === 'quiet';
  const seconds = Math.ceil(data.quiet_seconds ?? 0);
  const status = {
    entering: 'Отключение оборудования',
    quiet: 'Малый ход · работают критические системы',
    recovering: 'Восстановление питания',
  };
  return (
    <Section
      title="Тихий режим"
      buttons={
        <Button
          selected={enabled}
          disabled={
            phase === 'recovering' || (!enabled && !data.quiet_available)
          }
          onClick={() => act('quiet_running', { enabled: enabled ? 0 : 1 })}
        >
          {enabled ? 'Выйти' : 'Включить'}
        </Button>
      }
    >
      {phase
        ? status[phase]
        : data.quiet_available
          ? 'Отключит свет, оборудование и боевые системы'
          : 'Недоступен при текущем состоянии корабля'}
      {seconds > 0 && ` · ${seconds} с`}
    </Section>
  );
}

function Reaction() {
  const { act, data } = useBackend<Data>();
  return (
    <Section
      title={data.electric ? 'Нагрев плазмы' : 'Реакция'}
      buttons={
        <Button
          icon="power-off"
          selected={data.active}
          disabled={!!data.tripped}
          onClick={() => act('power')}
        >
          {data.active ? 'Остановить' : 'Запустить'}
        </Button>
      }
    >
      {data.meltdown_seconds != null && (
        <NoticeBox danger>
          До разрушения ядра {data.meltdown_seconds} с. Остановите установку.
        </NoticeBox>
      )}
      {!!data.tripped && (
        <NoticeBox danger>
          Аварийная остановка. Повторный пуск при {data.restart_temperature} °C
          или ниже.
        </NoticeBox>
      )}
      {!!data.overdrive && (
        <NoticeBox>
          {data.electric
            ? 'Форсаж с мостика: повышенный расход плазмы и электричества'
            : 'Форсаж с мостика: повышенный расход топлива'}
        </NoticeBox>
      )}
      {!!data.leaking && (
        <NoticeBox danger>Разгерметизация блока: утечка плазмы!</NoticeBox>
      )}
      <LabeledList>
        <LabeledList.Item label="Состояние">
          {data.thermal_status}
        </LabeledList.Item>
        {data.cruise && (
          <>
            <LabeledList.Item label="Ход корабля">
              {data.overdrive ? 'Форсаж' : cruisePhaseLabels[data.cruise.phase]}
              {data.cruise.no_brake ? ' · нет встречной тяги' : ''}
            </LabeledList.Item>
            <LabeledList.Item label="Контроллер тяги">
              {data.cruise.controller_ready ? 'Исправен' : 'Недоступен'}
              {data.cruise.controller_ready &&
                (data.cruise.safeties
                  ? ' · защита включена'
                  : ' · защита снята')}
            </LabeledList.Item>
            <LabeledList.Item label="Маршевая нагрузка">
              {data.applied_drive ?? 0} % от доступной штатной тяги
              {' · '}
              {data.drive_heat_watts ?? 0} Вт доп. нагрева
            </LabeledList.Item>
            {[1, 2, 4].includes(data.cruise.phase) && (
              <LabeledList.Item
                label={
                  data.cruise.phase === 1
                    ? 'Синхронизация'
                    : data.cruise.phase === 2
                      ? 'Крейсерский цикл'
                      : 'Перезагрузка'
                }
              >
                <ProgressBar value={data.cruise.progress}>
                  {data.cruise.phase === 4 && `${data.cruise.reboot} из 4 · `}
                  {Math.ceil(data.cruise.phase_seconds)} с
                </ProgressBar>
              </LabeledList.Item>
            )}
            {(data.cruise.blocked || data.cruise.reason) && (
              <LabeledList.Item label="Диагностика круиза">
                {data.cruise.blocked || data.cruise.reason}
              </LabeledList.Item>
            )}
          </>
        )}
        <LabeledList.Item label="Допуск тяги">
          {data.thrust_block_reason ?? 'Ядро готово'}
        </LabeledList.Item>
        <LabeledList.Item label="Режим">
          <Button selected={data.auto} onClick={() => act('auto')}>
            Автоматический
          </Button>
          <Button selected={!data.auto} onClick={() => act('auto')}>
            Ручной
          </Button>
        </LabeledList.Item>
        <LabeledList.Item label="Мощность (задание)">
          <Slider
            value={Math.min(data.level, 100)}
            disabled={!!data.auto}
            minValue={0}
            maxValue={100}
            step={5}
            unit="%"
            onChange={(_, value) => act('level', { value })}
          />
          <NumberInput
            value={data.level}
            disabled={!!data.auto}
            minValue={0}
            maxValue={data.max_level}
            step={5}
            unit="%"
            onChange={(value) => act('level', { value })}
          />{' '}
          {data.level > 100 && !data.auto && (
            <Box inline color="average">
              перегрузка
            </Box>
          )}
        </LabeledList.Item>
        <LabeledList.Item
          label={data.electric ? 'Задание нагревателя' : 'Цель реакции'}
        >
          {data.target} %
        </LabeledList.Item>
        <LabeledList.Item label="Отдача">
          <ProgressBar
            value={data.output / data.max_level}
            ranges={{
              good: [-Infinity, 100 / data.max_level],
              average: [100 / data.max_level, Infinity],
            }}
          >
            {data.output} %
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Температура">
          <ProgressBar
            value={data.temperature / data.critical_temperature}
            ranges={{
              good: [
                data.working_temperature / data.critical_temperature,
                data.warning_temperature / data.critical_temperature,
              ],
              average: [
                data.warning_temperature / data.critical_temperature,
                data.trip_temperature / data.critical_temperature,
              ],
              bad: [
                data.trip_temperature / data.critical_temperature,
                Infinity,
              ],
            }}
          >
            {data.temperature} °C
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item
          label={
            data.fuel_label ??
            (data.electric ? 'Подача плазмы' : 'Впрыск трития')
          }
        >
          {data.fuel_flow} моль/с, предел{' '}
          <NumberInput
            value={data.injection_limit}
            minValue={0}
            maxValue={data.injection_max}
            step={0.1}
            unit="моль/с"
            onChange={(value) => act('injection', { value })}
          />
        </LabeledList.Item>
        {data.fuel.map((gauge) => (
          <LabeledList.Item key={gauge.name} label={`Запас: ${gauge.name}`}>
            <ProgressBar
              value={gauge.capacity ? gauge.amount / gauge.capacity : 0}
              ranges={{
                good: [0.5, Infinity],
                average: [0.2, 0.5],
                bad: [-Infinity, 0.2],
              }}
            >
              {gauge.amount} {gauge.unit ?? 'моль'}
            </ProgressBar>
          </LabeledList.Item>
        ))}
        <LabeledList.Item
          label={
            data.exhaust_label ??
            (data.electric ? 'Магистраль плазмы' : 'Магистраль гелия')
          }
        >
          {data.exhaust_pressure} кПа
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
}

function Grid() {
  const { data } = useBackend<Data>();
  return (
    <Section title="Электросеть">
      {!data.grid && (
        <NoticeBox>
          {data.electric
            ? 'Под блоком нет кабеля: нагреватель не получает питание'
            : 'Под ядром нет кабеля: питание в сеть не идёт'}
        </NoticeBox>
      )}
      <LabeledList>
        <LabeledList.Item label={data.electric ? 'Потребление' : 'Выработка'}>
          {data.power} кВт
        </LabeledList.Item>
        {data.batteries.map((battery, index) => (
          <LabeledList.Item key={index} label={`СМЕС ${index + 1}`}>
            <ProgressBar
              value={battery.charge / 100}
              ranges={{
                good: [0.5, Infinity],
                average: [0.2, 0.5],
                bad: [-Infinity, 0.2],
              }}
            >
              {battery.charge} %
              {battery.stored_kj != null && ` · ${battery.stored_kj} кДж`}
            </ProgressBar>
            <Box color={battery.fault ? 'bad' : undefined}>
              {battery.fault
                ? 'СМЕС недоступен'
                : `Вход ${Math.round(battery.input)} Вт · выход ${Math.round(battery.output ?? 0)} Вт`}
            </Box>
          </LabeledList.Item>
        ))}
      </LabeledList>
    </Section>
  );
}

function Circuits() {
  const { data } = useBackend<Data>();
  const systems = data.ship_systems;
  if (!systems) {
    return null;
  }
  const rows: readonly [string, SystemTelemetry][] = [
    ['Регуляторы тяги', systems.engine],
    ['Щиты', systems.shield],
    [
      'Заряд орудий',
      {
        ...systems.weapon,
        status: systems.weapons.length
          ? systems.weapon.status
          : 'Орудия отсутствуют',
      },
    ],
    ['Пассивный радар', systems.passive_radar],
    ['Заряд сонара', systems.active_radar],
    [
      'Стелс',
      {
        status: stealthStatusLabel(systems.stealth),
        watts: systems.stealth?.watts ?? null,
        requested: systems.stealth?.requested ? systems.stealth.rated_watts : 0,
      },
    ],
  ] as const;
  return (
    <Section title="Боевое питание">
      <LabeledList>
        <LabeledList.Item label="Остаток сети">
          {systems.available == null ? (
            'Распределитель недоступен'
          ) : (
            <span title="После обычной нагрузки">
              {Math.round(systems.available)} Вт
            </span>
          )}
        </LabeledList.Item>
        {rows.map(([label, { watts, requested, effect, status }]) => {
          const power =
            watts == null
              ? null
              : `${Math.round(watts)}${requested ? ` / ${Math.round(requested)}` : ''} Вт`;
          const detail = [status, effect != null ? `${effect} %` : null]
            .filter(Boolean)
            .join(' · ');
          return (
            <LabeledList.Item key={label} label={label}>
              {watts != null && requested != null && requested > 0 ? (
                <ProgressBar
                  value={watts / requested}
                  ranges={{ good: [1, Infinity], average: [0, 1] }}
                >
                  {power}
                </ProgressBar>
              ) : (
                power
              )}
              {detail && <Box fontSize={0.9}>{detail}</Box>}
              {!power && !detail && 'Нет данных'}
            </LabeledList.Item>
          );
        })}
      </LabeledList>
      {!!systems.nozzles.length && (
        <Collapsible mt={1} title={`Сопла (${systems.nozzles.length})`}>
          {systems.nozzles.map((nozzle, index) => (
            <Box key={index}>
              {index + 1}. {nozzle.name} · {nozzle.thrust} % · {nozzle.status}
            </Box>
          ))}
        </Collapsible>
      )}
      {!!systems.weapons.length && (
        <Collapsible title={`Орудия (${systems.weapons.length})`}>
          {systems.weapons.map((weapon, index) => (
            <Box key={index}>
              {weapon.name} ·{' '}
              {weapon.status === 'quiet'
                ? 'Тихий режим'
                : weaponStatusLabels[weapon.status]}
            </Box>
          ))}
        </Collapsible>
      )}
    </Section>
  );
}

function Safety() {
  const { act, data } = useBackend<Data>();
  return (
    <Section title="Безопасность">
      <LabeledList>
        <LabeledList.Item label="Аварийная блокировка">
          <Button.Confirm
            color={data.interlock ? 'good' : 'bad'}
            confirmContent={data.interlock ? 'Снять защиту?' : 'Включить?'}
            onClick={() => act('interlock')}
          >
            {data.interlock ? 'Включена' : 'Отключена'}
          </Button.Confirm>
        </LabeledList.Item>
        <LabeledList.Item label="Готовность / отсечка">
          {data.working_temperature} / {data.trip_temperature} °C
        </LabeledList.Item>
        <LabeledList.Item label="Повреждение / разрыв">
          {data.damage_temperature} / {data.critical_temperature} °C
        </LabeledList.Item>
        <LabeledList.Item label="Теплообмен с камерой">
          {data.chamber_heat
            ? `${Math.abs(data.chamber_heat)} кВт ${data.chamber_heat > 0 ? 'в камеру' : 'из камеры'}`
            : '0 кВт'}
        </LabeledList.Item>
        {data.coolant_heat !== undefined && (
          <LabeledList.Item label="Отвод тепла в контур">
            {data.coolant_heat} кВт
            {data.coolant_status && <Box>{data.coolant_status}</Box>}
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Радиация">
          {data.radiation ? `до ${data.radiation} клеток` : 'нет'}
        </LabeledList.Item>
        <LabeledList.Item label="Температура отсека">
          {data.room_temperature ?? '—'} °C
        </LabeledList.Item>
      </LabeledList>
      {!data.interlock && (
        <NoticeBox danger mt={1}>
          Без блокировки перегретый {data.electric ? 'блок' : 'реактор'} не
          остановится и может взорваться
        </NoticeBox>
      )}
    </Section>
  );
}
