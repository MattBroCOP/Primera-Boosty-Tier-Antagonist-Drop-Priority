import { useState } from 'react';
import {
  Box,
  Button,
  NoticeBox,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { NtosWindow, Window } from '../layouts';
import { Access } from './CommandTablet/Access';
import type { CommandData } from './CommandTablet/data';
import { Finance } from './CommandTablet/Finance';
import { History } from './CommandTablet/History';
import { Orders } from './CommandTablet/Orders';
import { Tasks } from './CommandTablet/Tasks';

const title = 'Командный планшет NanoTrasen';
const pages = {
  finance: { label: 'Финансы', icon: 'wallet' },
  tasks: { label: 'Поручения', icon: 'clipboard-list' },
  orders: { label: 'Закупки', icon: 'boxes-stacked' },
  history: { label: 'Журнал', icon: 'clock-rotate-left' },
  access: { label: 'Доступ', icon: 'user-shield' },
};

type Page = keyof typeof pages;
type View = { page: Page; reference?: string; decisionOnly?: boolean };

export function CommandTablet() {
  const { data } = useBackend<CommandData>();
  if (data.pda) {
    return (
      <NtosWindow title="Поручения NanoTrasen" width={520} height={540}>
        <NtosWindow.Content>
          <TabletContent />
        </NtosWindow.Content>
      </NtosWindow>
    );
  }

  return (
    <Window title={title} theme="ntos" width={790} height={610}>
      <Window.Content>
        <TabletContent />
      </Window.Content>
    </Window>
  );
}

function TabletContent() {
  const { act, data } = useBackend<CommandData>();
  const [actingLogin, setActingLogin] = useState(false);
  const [actingCode, setActingCode] = useState('');
  const showActingLogin = !!data.canUseActingCode && !data.pda;
  const codeReady = /^[a-f\d]{12}$/i.test(actingCode.trim());

  function signInAsActing() {
    if (!codeReady) return;
    act('sign_in', { actingCode: actingCode.trim() });
    setActingCode('');
  }

  if (data.frozen) {
    return (
      <NoticeBox danger>
        Планшет заблокирован. Разблокировать его может капитан с другого
        командного планшета.
      </NoticeBox>
    );
  }

  if (!data.authenticated) {
    return (
      <Section title="Служебный вход">
        {!!data.notice && <NoticeBox danger>{data.notice}</NoticeBox>}
        <Box mb={1}>
          {data.pda
            ? 'Вставьте личную служебную ID-карту, чтобы открыть поручения.'
            : 'Возьмите личную служебную ID-карту и войдите в планшет.'}
        </Box>
        <Button icon="id-card" onClick={() => act('sign_in')}>
          Войти по ID-карте
        </Button>
        {showActingLogin && (
          <Button
            icon="user-shield"
            selected={actingLogin}
            onClick={() => {
              setActingLogin(!actingLogin);
              setActingCode('');
            }}
          >
            Войти как ИО капитана
          </Button>
        )}
        {showActingLogin && actingLogin && (
          <Box mt={1}>
            <label htmlFor="acting-captain-code">
              Код из сейфа с запасной ID
            </label>
            <Stack mt={0.5} align="center" wrap="wrap">
              <Stack.Item>
                <input
                  id="acting-captain-code"
                  className="Input Input--monospace"
                  type="password"
                  autoComplete="off"
                  maxLength={12}
                  value={actingCode}
                  onChange={(event) => setActingCode(event.currentTarget.value)}
                  onKeyDown={(event) => {
                    if (event.key === 'Enter') {
                      event.preventDefault();
                      signInAsActing();
                    }
                  }}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="key"
                  disabled={!codeReady}
                  onClick={signInAsActing}
                >
                  Активировать код
                </Button>
              </Stack.Item>
            </Stack>
          </Box>
        )}
      </Section>
    );
  }

  return (
    <Workspace
      key={`${data.role ?? ''}:${data.deviceId ?? ''}:${data.memberId ?? ''}`}
    />
  );
}

function Workspace() {
  const { act, data } = useBackend<CommandData>();
  const [view, setView] = useState<View>({ page: 'finance' });
  const employee = !!data.pda;
  const readOnly = !!data.adjunct;
  const personalOrders =
    employee &&
    (!!data.orders?.length ||
      !!data.requestDepartments?.length ||
      !!data.cargoLogistics);
  const page = employee
    ? personalOrders && view.page === 'orders'
      ? 'orders'
      : 'tasks'
    : view.page === 'access' && !data.canAdmin
      ? 'finance'
      : view.page;
  const visiblePages: Page[] = employee
    ? ['tasks', 'orders']
    : (Object.keys(pages) as Page[]).filter(
        (key) => key !== 'access' || data.canAdmin,
      );

  return (
    <Stack vertical fill>
      <Stack.Item>
        <Stack align="center" wrap="wrap" ml={1} mr={1}>
          <Stack.Item grow>
            <Box bold>{data.roleLabel || 'Сотрудник станции'}</Box>
          </Stack.Item>
          {readOnly && <Stack.Item color="label">Только просмотр</Stack.Item>}
          {!!data.deviceId && (
            <Stack.Item color="label">Планшет №{data.deviceId}</Stack.Item>
          )}
          {!data.pda && (
            <Stack.Item>
              <Button
                icon="right-from-bracket"
                color="transparent"
                onClick={() => act('sign_out')}
              >
                Выйти
              </Button>
            </Stack.Item>
          )}
        </Stack>
      </Stack.Item>
      {(!employee || personalOrders) && (
        <Stack.Item>
          <Tabs fluid scrollable>
            {visiblePages.map((key) => (
              <Tabs.Tab
                key={key}
                icon={pages[key].icon}
                selected={page === key}
                onClick={() => setView({ page: key })}
              >
                {employee && key === 'orders'
                  ? data.cargoLogistics
                    ? 'Снабжение'
                    : 'Мои заявки'
                  : pages[key].label}
              </Tabs.Tab>
            ))}
          </Tabs>
        </Stack.Item>
      )}
      {!!data.notice && (
        <Stack.Item>
          {data.noticeKind === 'bad' ? (
            <NoticeBox danger>{data.notice}</NoticeBox>
          ) : (
            <NoticeBox success={data.noticeKind === 'good'}>
              {data.notice}
            </NoticeBox>
          )}
        </Stack.Item>
      )}
      <Stack.Item grow basis={0} style={{ minHeight: 0, overflowY: 'auto' }}>
        {page === 'finance' && (
          <Finance
            openOrders={(reference, decisionOnly) =>
              setView({ page: 'orders', reference, decisionOnly })
            }
            openTasks={(reference, decisionOnly) =>
              setView({ page: 'tasks', reference, decisionOnly })
            }
            openHistory={() => setView({ page: 'history' })}
          />
        )}
        {page === 'tasks' && (
          <Tasks
            key={`${view.reference ?? ''}:${!!view.decisionOnly}`}
            employee={!!employee}
            reference={view.reference}
            decisionOnly={view.decisionOnly}
          />
        )}
        {page === 'orders' && (
          <Orders
            key={`${view.reference ?? ''}:${!!view.decisionOnly}`}
            reference={view.reference}
            decisionOnly={view.decisionOnly}
            openHistory={
              employee
                ? undefined
                : (reference) => setView({ page: 'history', reference })
            }
          />
        )}
        {page === 'history' && (
          <History
            key={view.reference ?? ''}
            reference={view.reference}
            openTask={(reference) => setView({ page: 'tasks', reference })}
            openOrder={(reference) => setView({ page: 'orders', reference })}
          />
        )}
        {page === 'access' && <Access />}
      </Stack.Item>
    </Stack>
  );
}
