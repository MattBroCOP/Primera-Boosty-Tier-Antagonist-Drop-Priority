import { useMemo, useState } from 'react';
import {
  Box,
  Button,
  Input,
  LabeledList,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';
import { useBackend } from '../../backend';
import { type CommandData, taskStates } from './data';
import { Credits, EntrySelect } from './Fields';

const operationNames: Record<string, string> = {
  opening: 'Начальный баланс',
  grant: 'Грант',
  trade: 'Торговые поступления',
  trade_bonus: 'Торговая надбавка',
  contract: 'Экспедиционный контракт',
  transfer: 'Перевод',
  bonus: 'Премия',
  salary: 'Зарплата',
  admin: 'Корректировка баланса',
  expense: 'Списание',
  income: 'Поступление',
  purchase: 'Закупка',
  refund: 'Возврат',
  reserve: 'Резервирование',
  release: 'Освобождение резерва',
  task: 'Поручение',
  order: 'Заявка на закупку',
  freeze: 'Блокировка планшета',
  unfreeze: 'Разблокировка планшета',
};

const operationName = (type: string) =>
  operationNames[type] ?? taskStates[type]?.[0] ?? type;

const operationReference = (entry: CommandData['history'][number]) =>
  entry.reference ?? (entry.type === 'purchase' ? entry.id : undefined);

export function History(props: {
  reference?: string;
  openTask: (reference: string) => void;
  openOrder: (reference: string) => void;
}) {
  const { data } = useBackend<CommandData>();
  const { budgets = [], orders = [], tasks = [] } = data;
  const history = useMemo(
    () =>
      [
        ...(data.history ?? []),
        ...tasks.flatMap((task) => task.history ?? []),
      ].sort((left, right) => right.time.localeCompare(left.time)),
    [data.history, tasks],
  );
  const [type, setType] = useState('');
  const [account, setAccount] = useState('');
  const [since, setSince] = useState('');
  const [query, setQuery] = useState('');
  const [reference, setReference] = useState(props.reference);
  const types = useMemo(
    () =>
      [...new Set(history.map((entry) => entry.type))].map((id) => ({
        id,
        name: operationName(id),
      })),
    [history],
  );
  const accountFilter =
    history.some((entry) => entry.account) && budgets.length > 0;
  const timeValid = !since || /^([01]\d|2[0-3]):[0-5]\d$/.test(since);
  const filtered = useMemo(() => {
    const search = query.trim().toLowerCase();
    return history.filter(
      (entry) =>
        (!type || entry.type === type) &&
        (!account || !accountFilter || entry.account === account) &&
        (!reference || operationReference(entry) === reference) &&
        (!timeValid || !since || entry.time >= since) &&
        (!search ||
          [
            entry.reason,
            entry.actor,
            entry.from,
            entry.to,
            entry.reference,
            entry.id,
          ]
            .join(' ')
            .toLowerCase()
            .includes(search)),
    );
  }, [
    history,
    query,
    type,
    account,
    accountFilter,
    reference,
    timeValid,
    since,
  ]);

  return (
    <Section
      title={reference ? `Журнал заявки №${reference}` : 'Журнал смены'}
      buttons={
        reference && (
          <Button icon="arrow-left" onClick={() => setReference(undefined)}>
            Весь журнал
          </Button>
        )
      }
    >
      {history.length > 0 && (
        <LabeledList>
          <LabeledList.Item label="Вид записи">
            <EntrySelect
              options={[{ id: '', name: 'Все записи' }, ...types]}
              value={type}
              onChange={setType}
              placeholder="Все записи"
            />
          </LabeledList.Item>
          {accountFilter && (
            <LabeledList.Item label="Счёт">
              <EntrySelect
                options={[{ id: '', name: 'Все счета' }, ...budgets]}
                value={account}
                onChange={setAccount}
                placeholder="Все счета"
              />
            </LabeledList.Item>
          )}
          <LabeledList.Item label="Начиная с">
            <Input
              width={6}
              value={since}
              maxLength={5}
              onChange={setSince}
              placeholder="ЧЧ:ММ"
            />
            {!timeValid && (
              <Box inline color="average" ml={1}>
                Введите время в формате ЧЧ:ММ.
              </Box>
            )}
          </LabeledList.Item>
          <LabeledList.Item label="Поиск">
            <Input
              fluid
              value={query}
              onChange={setQuery}
              placeholder="Основание, участник или номер"
            />
          </LabeledList.Item>
        </LabeledList>
      )}
      {!filtered.length ? (
        <Box color="label" mt={history.length ? 1 : 0}>
          {history.length
            ? 'Записей по этим условиям нет.'
            : 'Записей за смену пока нет.'}
        </Box>
      ) : (
        <Table mt={1}>
          <Table.Row header>
            <Table.Cell header color="label" pb={0.75}>
              Время
            </Table.Cell>
            <Table.Cell header color="label" pb={0.75} pl={1}>
              Операция
            </Table.Cell>
            <Table.Cell header color="label" pb={0.75} pl={1} textAlign="right">
              Сумма
            </Table.Cell>
            <Table.Cell header color="label" pb={0.75} pl={1} textAlign="right">
              Остаток
            </Table.Cell>
          </Table.Row>
          {filtered.map((entry, index) => {
            const reference = operationReference(entry);
            const link =
              reference &&
              (orders.some((order) => order.id === reference)
                ? props.openOrder
                : tasks.some((task) => task.id === reference) &&
                  props.openTask);
            return (
              <Table.Row
                key={`${entry.id ?? ''}:${entry.account ?? ''}:${index}`}
                className="candystripe"
              >
                <Table.Cell
                  collapsing
                  verticalAlign="top"
                  color="label"
                  py={0.75}
                >
                  {entry.time}
                </Table.Cell>
                <Table.Cell
                  py={0.75}
                  pl={1}
                  style={{ overflowWrap: 'anywhere' }}
                >
                  <Box bold>{operationName(entry.type)}</Box>
                  {!!entry.reason && <Box>{entry.reason}</Box>}
                  {(entry.actor || entry.from || entry.to) && (
                    <Stack wrap="wrap" color="label">
                      {entry.actor && <Stack.Item>{entry.actor}</Stack.Item>}
                      {(entry.from || entry.to) && (
                        <Stack.Item>
                          {[entry.from, entry.to].filter(Boolean).join(' → ')}
                        </Stack.Item>
                      )}
                    </Stack>
                  )}
                  {reference &&
                    (link ? (
                      <Button
                        compact
                        color="transparent"
                        icon="arrow-up-right-from-square"
                        onClick={() => link(reference)}
                      >
                        {reference}
                      </Button>
                    ) : (
                      <Box color="label">{reference}</Box>
                    ))}
                </Table.Cell>
                <Table.Cell
                  collapsing
                  textAlign="right"
                  verticalAlign="top"
                  py={0.75}
                  pl={1}
                  color={
                    entry.amount != null && entry.amount > 0
                      ? 'good'
                      : undefined
                  }
                >
                  {entry.amount == null ? (
                    '—'
                  ) : (
                    <Credits value={entry.amount} signed />
                  )}
                </Table.Cell>
                <Table.Cell
                  collapsing
                  textAlign="right"
                  verticalAlign="top"
                  py={0.75}
                  pl={1}
                  pr={0.75}
                >
                  {entry.balance == null ? (
                    '—'
                  ) : (
                    <Credits value={entry.balance} />
                  )}
                </Table.Cell>
              </Table.Row>
            );
          })}
        </Table>
      )}
    </Section>
  );
}
