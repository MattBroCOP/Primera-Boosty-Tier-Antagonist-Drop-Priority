import { useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  Divider,
  Input,
  LabeledList,
  Section,
  Stack,
} from 'tgui-core/components';
import { useBackend } from '../../backend';
import {
  type CommandData,
  type Entry,
  isOrderDecision,
  type Order,
  orderStates,
  wholeNumber,
} from './data';
import { Credits, crewOption, EntrySelect, Status } from './Fields';

const orderFilters = [
  { id: '', name: 'Все состояния' },
  { id: 'decision', name: 'Требуют решения' },
  ...Object.entries(orderStates).map(([id, [name]]) => ({ id, name })),
];
const cargoOrderFilters = [
  ...orderFilters.slice(0, 2),
  { id: 'to_buy', name: 'К закупке' },
  { id: 'to_deliver', name: 'К доставке' },
  ...orderFilters.slice(2),
];

export function Orders(props: {
  reference?: string;
  decisionOnly?: boolean;
  openHistory?: (reference: string) => void;
}) {
  const { data } = useBackend<CommandData>();
  const { orders = [], budgets = [], pda, requestDepartments } = data;
  const cargoView = !!(data.canCargo || data.cargoLogistics);
  const [filter, setFilter] = useState(props.decisionOnly ? 'decision' : '');
  const [selected, setSelected] = useState(props.reference ?? '');
  const [creating, setCreating] = useState(false);
  const sources = useMemo(
    () =>
      pda
        ? (requestDepartments ?? [])
        : budgets.filter((budget) => budget.canSpend),
    [pda, requestDepartments, budgets],
  );
  const visible = useMemo(
    () =>
      orders.filter((order) => {
        switch (filter) {
          case 'decision':
            return isOrderDecision(order);
          case 'to_buy':
            return order.status === 'approved' && order.purchased < order.count;
          case 'to_deliver':
            return order.purchased > order.delivered;
          default:
            return !filter || order.status === filter;
        }
      }),
    [orders, filter],
  );
  const order = orders.find((order) => order.id === selected);
  const canCreate =
    !!(pda || data.canWrite) && !data.adjunct && sources.length > 0;

  if (creating && canCreate) {
    return <OrderForm sources={sources} close={() => setCreating(false)} />;
  }
  if (order) {
    return (
      <OrderDetail
        key={order.id}
        order={order}
        close={() => setSelected('')}
        openHistory={props.openHistory}
      />
    );
  }

  return (
    <Section
      title={
        cargoView
          ? 'Очередь снабжения'
          : pda
            ? 'Мои заявки и грузы'
            : 'Ведомственные закупки'
      }
      buttons={
        canCreate && (
          <Button icon="plus" onClick={() => setCreating(true)}>
            Новая заявка
          </Button>
        )
      }
    >
      <Box mb={1} width={18} maxWidth="100%">
        <EntrySelect
          options={cargoView ? cargoOrderFilters : orderFilters}
          value={filter}
          onChange={setFilter}
          placeholder="Все состояния"
        />
      </Box>
      {!visible.length ? (
        <Box color="label">
          {filter
            ? 'Заявок с этим состоянием нет.'
            : 'Заявок за смену пока нет.'}
        </Box>
      ) : (
        <Stack vertical>
          {visible.map((row) => (
            <Stack.Item key={row.id} className="candystripe" p={0.75}>
              <Stack align="center" wrap="wrap">
                <Stack.Item grow basis="20rem" style={{ minWidth: 0 }}>
                  <Box bold style={{ overflowWrap: 'anywhere' }}>
                    {row.title}
                  </Box>
                  <Box color="label">
                    №{row.id} · {row.department} · {row.count} ед.
                  </Box>
                  {cargoView && <CargoRoute order={row} />}
                </Stack.Item>
                <Stack.Item>
                  <Status value={row.status} states={orderStates} />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="chevron-right"
                    iconPosition="right"
                    onClick={() => setSelected(row.id)}
                  >
                    Открыть
                  </Button>
                </Stack.Item>
              </Stack>
            </Stack.Item>
          ))}
        </Stack>
      )}
    </Section>
  );
}

function CargoRoute({ order }: { order: Order }) {
  const toBuy = order.count - order.purchased;
  return (
    <Box mt={0.5} style={{ overflowWrap: 'anywhere' }}>
      {order.status === 'approved' && !!order.hub && toBuy > 0 && (
        <Box>
          Закупить {toBuy} шт. · {order.pack} · {order.hub}
        </Box>
      )}
      {order.pickups?.map((pickup) => (
        <Box key={pickup.id}>
          Забрать {pickup.remaining} шт. · {pickup.pack} · {pickup.hub}
        </Box>
      ))}
      <Box color="label">
        Выдача · {order.destination}
        {order.recipientName && ` · ${order.recipientName}`}
      </Box>
    </Box>
  );
}

function OrderForm(props: { sources: Entry[]; close: () => void }) {
  const { act, data } = useBackend<CommandData>();
  const { crew = [], pda } = data;
  const { sources } = props;
  const [department, setDepartment] = useState(sources[0]?.id ?? '');
  const [title, setTitle] = useState('');
  const [count, setCount] = useState('1');
  const [destination, setDestination] = useState('');
  const [reason, setReason] = useState('');
  const [recipient, setRecipient] = useState('');
  const quantity = wholeNumber(count, 100);

  return (
    <Section
      title="Новая заявка"
      buttons={
        <Button icon="arrow-left" onClick={props.close}>
          К заявкам
        </Button>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Счёт отдела">
          <EntrySelect
            options={sources}
            value={department}
            onChange={setDepartment}
            placeholder="Выберите счёт отдела"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Товар">
          <Input
            autoFocus
            fluid
            maxLength={120}
            value={title}
            onChange={setTitle}
            placeholder="Что нужно закупить"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Количество">
          <Input
            width={12}
            value={count}
            onChange={setCount}
            placeholder="От 1 до 100"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Место выдачи">
          <Input
            fluid
            maxLength={120}
            value={destination}
            onChange={setDestination}
            placeholder="Куда доставить груз"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Основание">
          <Input
            fluid
            maxLength={400}
            value={reason}
            onChange={setReason}
            placeholder="Для какой работы нужен груз"
          />
        </LabeledList.Item>
        {!pda && crew.length > 0 && (
          <LabeledList.Item label="Получатель">
            <EntrySelect
              options={[
                { id: '', name: 'Без назначения' },
                ...crew.map(crewOption),
              ]}
              value={recipient}
              onChange={setRecipient}
              placeholder="Без назначения"
              search
            />
          </LabeledList.Item>
        )}
      </LabeledList>
      <Box mt={1}>
        <Button
          icon="paper-plane"
          disabled={
            !title.trim() ||
            !quantity ||
            !destination.trim() ||
            !sources.some((source) => source.id === department)
          }
          onClick={() => {
            act('create_order', {
              title: title.trim(),
              count: quantity,
              destination: destination.trim(),
              reason: reason.trim(),
              department,
              recipient: recipient || undefined,
            });
            props.close();
          }}
        >
          {pda ? 'Отправить главе отдела' : 'Отправить в снабжение'}
        </Button>
      </Box>
    </Section>
  );
}

function OrderDetail(props: {
  order: Order;
  close: () => void;
  openHistory?: (reference: string) => void;
}) {
  const { order, close, openHistory } = props;
  const { act, data } = useBackend<CommandData>();
  const [proposing, setProposing] = useState(false);
  const [comment, setComment] = useState('');
  const [count, setCount] = useState('1');
  const [pickupId, setPickupId] = useState('');
  const pickups = order.pickups ?? [];
  const pickup =
    pickups.length === 1
      ? pickups[0]
      : pickups.find((entry) => entry.id === pickupId);
  const editable = !data.adjunct;
  const offer = editable && order.canPropose;
  const reviewable = editable && order.canReview;
  const approvable = editable && order.canApprove;
  const cancelable = editable && order.canCancel;
  const dispatchable = editable && order.canDispatch;
  const receivable = editable && order.canReceive;
  const deliverable = pickups.length
    ? (pickup?.remaining ?? 0)
    : order.purchased - order.delivered;
  const acceptable = order.delivered - order.received;
  const quantity = wholeNumber(count);
  const available = data.budgets?.find(
    (budget) => budget.id === order.departmentId,
  )?.available;
  const insufficient =
    available != null && order.total != null && order.total > available;

  return (
    <Stack vertical>
      <Stack.Item>
        <Section
          title={order.title}
          buttons={
            <>
              {!!openHistory && (
                <Button
                  icon="clock-rotate-left"
                  onClick={() => openHistory(order.id)}
                >
                  Журнал заявки
                </Button>
              )}
              <Button icon="arrow-left" onClick={close}>
                {data.pda ? 'К грузам' : 'К заявкам'}
              </Button>
            </>
          }
        >
          <LabeledList>
            <LabeledList.Item label="Состояние">
              <Status value={order.status} states={orderStates} />
            </LabeledList.Item>
            <LabeledList.Item label="Отдел">
              {order.department}
            </LabeledList.Item>
            {!!order.requesterName && (
              <LabeledList.Item label="Заявитель">
                {order.requesterName}
              </LabeledList.Item>
            )}
            <LabeledList.Item label="Место выдачи">
              {order.destination}
            </LabeledList.Item>
            {!!order.recipientName && (
              <LabeledList.Item label="Получатель">
                {order.recipientName}
              </LabeledList.Item>
            )}
            {!!order.reason && (
              <LabeledList.Item label="Основание">
                {order.reason}
              </LabeledList.Item>
            )}
          </LabeledList>
          <Divider />
          <Stack justify="space-between" wrap="wrap">
            <Stack.Item>
              Заказано{' '}
              <Box inline bold>
                {order.count}
              </Box>
            </Stack.Item>
            <Stack.Item>
              Куплено{' '}
              <Box inline bold>
                {order.purchased}
              </Box>
            </Stack.Item>
            <Stack.Item>
              Доставлено{' '}
              <Box inline bold>
                {order.delivered}
              </Box>
            </Stack.Item>
            <Stack.Item>
              Получено{' '}
              <Box inline bold>
                {order.received}
              </Box>
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      {pickups.length > 0 && (
        <Stack.Item>
          <Section title="Забрать с выходной площадки узла">
            <LabeledList>
              {pickups.map((entry) => (
                <LabeledList.Item key={entry.id} label={entry.hub}>
                  {entry.pack} · {entry.remaining} шт.
                </LabeledList.Item>
              ))}
            </LabeledList>
          </Section>
        </Stack.Item>
      )}
      {!!order.hub && (
        <Stack.Item>
          <Section title="Предложение снабжения">
            <LabeledList>
              <LabeledList.Item label="Торговый узел">
                {order.hub}
              </LabeledList.Item>
              {!!order.pack && (
                <LabeledList.Item label="Позиция">
                  {order.pack}
                </LabeledList.Item>
              )}
              {order.unitPrice != null && (
                <LabeledList.Item label="Цена за единицу">
                  <Credits value={order.unitPrice} />
                </LabeledList.Item>
              )}
              {order.total != null && (
                <LabeledList.Item label="Лимит закупки">
                  <Credits value={order.total} />
                </LabeledList.Item>
              )}
              {!!order.expires && (
                <LabeledList.Item label="Действует до">
                  {order.expires}
                </LabeledList.Item>
              )}
              {!!approvable && available != null && (
                <LabeledList.Item label="Свободно на счёте">
                  <Credits value={available} />
                </LabeledList.Item>
              )}
            </LabeledList>
          </Section>
        </Stack.Item>
      )}
      {!!(
        offer ||
        reviewable ||
        approvable ||
        cancelable ||
        dispatchable ||
        receivable
      ) && (
        <Stack.Item>
          <Section title="Действия по заявке">
            {offer && !proposing && (
              <Button icon="file-invoice" onClick={() => setProposing(true)}>
                Подготовить предложение
              </Button>
            )}
            {!!approvable && (
              <Button.Confirm
                icon="check"
                disabled={insufficient}
                confirmContent="Утвердить и зарезервировать"
                onClick={() => act('approve_order', { id: order.id })}
              >
                Утвердить предложение
              </Button.Confirm>
            )}
            {!!approvable && insufficient && (
              <Box color="bad" mt={0.75}>
                На счёте недостаточно свободных средств для резерва.
              </Box>
            )}
            {!!reviewable && (
              <Button
                icon="check"
                onClick={() =>
                  act('review_order', { id: order.id, approve: true })
                }
              >
                Согласовать и отправить в карго
              </Button>
            )}
            {!!dispatchable && pickups.length > 1 && (
              <EntrySelect
                options={pickups.map((entry) => ({
                  id: entry.id,
                  name: `${entry.hub} · ${entry.pack} · ${entry.remaining} шт.`,
                }))}
                value={pickupId}
                onChange={setPickupId}
                placeholder="Выберите доставленную партию"
              />
            )}
            {!!(dispatchable || receivable) && (
              <Box mt={1}>
                <Box inline mr={1} color="label">
                  Количество к передаче
                </Box>
                <Input width={6} value={count} onChange={setCount} />
                {!!dispatchable && (
                  <Button
                    icon="truck"
                    ml={1}
                    disabled={!quantity || quantity > deliverable}
                    onClick={() =>
                      act('dispatch_order', {
                        id: order.id,
                        count: quantity,
                        pickup: pickup?.id,
                        expectedRevision: pickup?.revision,
                      })
                    }
                  >
                    Отметить доставку
                  </Button>
                )}
                {!!receivable && (
                  <Button
                    icon="box-open"
                    ml={1}
                    disabled={!quantity || quantity > acceptable}
                    onClick={() =>
                      act('receive_order', { id: order.id, count: quantity })
                    }
                  >
                    Подтвердить получение
                  </Button>
                )}
              </Box>
            )}
            {!!(cancelable || approvable || reviewable) && (
              <Box mt={1}>
                <Input
                  width={20}
                  maxWidth="100%"
                  maxLength={400}
                  value={comment}
                  onChange={setComment}
                  placeholder={
                    reviewable
                      ? 'Причина отказа'
                      : 'Причина пересмотра или отмены'
                  }
                />
                {!!reviewable && (
                  <Button.Confirm
                    icon="xmark"
                    ml={1}
                    color="bad"
                    disabled={!comment.trim()}
                    confirmContent="Подтвердить отказ"
                    onClick={() =>
                      act('review_order', {
                        id: order.id,
                        approve: false,
                        comment: comment.trim(),
                      })
                    }
                  >
                    Отклонить заявку
                  </Button.Confirm>
                )}
                {!!approvable && (
                  <Button
                    icon="rotate-left"
                    ml={1}
                    disabled={!comment.trim()}
                    onClick={() =>
                      act('return_order', {
                        id: order.id,
                        comment: comment.trim(),
                      })
                    }
                  >
                    Вернуть на согласование
                  </Button>
                )}
                {!!cancelable && (
                  <Button.Confirm
                    icon="xmark"
                    ml={1}
                    color="bad"
                    disabled={!comment.trim()}
                    confirmContent="Подтвердить отмену остатка"
                    onClick={() =>
                      act('cancel_order', {
                        id: order.id,
                        comment: comment.trim(),
                      })
                    }
                  >
                    Отменить остаток
                  </Button.Confirm>
                )}
              </Box>
            )}
          </Section>
        </Stack.Item>
      )}
      {!!offer && proposing && (
        <Stack.Item>
          <ProposalForm order={order} close={() => setProposing(false)} />
        </Stack.Item>
      )}
    </Stack>
  );
}

function ProposalForm(props: { order: Order; close: () => void }) {
  const { order, close } = props;
  const { act, data } = useBackend<CommandData>();
  const { hubs = [] } = data;
  const [hub, setHub] = useState('');
  const [pack, setPack] = useState('');
  const [price, setPrice] = useState('');
  const [duration, setDuration] = useState('10');
  const hasHub = hubs.some((entry) => entry.id === hub);
  const catalogReady = hasHub && data.catalogHub === hub;
  const catalog = catalogReady ? (data.catalog ?? []) : [];
  const unitPrice = wholeNumber(price);
  const minutes = wholeNumber(duration, 60);
  const valid =
    catalog.some((entry) => entry.id === pack) &&
    unitPrice !== undefined &&
    !!minutes;

  return (
    <Section
      title="Новое предложение"
      buttons={<Button onClick={close}>Свернуть</Button>}
    >
      <LabeledList>
        <LabeledList.Item label="Торговый узел">
          <EntrySelect
            options={hubs}
            value={hub}
            onChange={(nextHub) => {
              if (nextHub !== hub) {
                setHub(nextHub);
                setPack('');
              }
              act('select_catalog_hub', { hub: nextHub });
            }}
            placeholder={hubs.length ? 'Выберите узел' : 'Нет доступных узлов'}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Позиция каталога">
          {catalog.length ? (
            <CatalogSelect
              key={hub}
              options={catalog}
              value={pack}
              onChange={setPack}
            />
          ) : (
            <Box color="label">
              <span role="status">
                {!hasHub
                  ? 'Выберите торговый узел'
                  : catalogReady
                    ? 'В этом узле нет доступных товаров'
                    : 'Загружаем каталог узла…'}
              </span>
            </Box>
          )}
        </LabeledList.Item>
        <LabeledList.Item label="Лимит за единицу, кр.">
          <Input width={12} value={price} onChange={setPrice} />
        </LabeledList.Item>
        <LabeledList.Item label="Срок действия, мин.">
          <Input
            width={12}
            value={duration}
            onChange={setDuration}
            placeholder="До 60 минут"
          />
        </LabeledList.Item>
      </LabeledList>
      <Box mt={1}>
        <Button
          icon="paper-plane"
          disabled={!valid}
          onClick={() => {
            act('propose_order', {
              id: order.id,
              hub,
              pack,
              unitPrice,
              minutes,
            });
            close();
          }}
        >
          Отправить на согласование
        </Button>
      </Box>
    </Section>
  );
}

function CatalogSelect(props: {
  options: Entry[];
  value: string;
  onChange: (value: string) => void;
}) {
  const { options, value, onChange } = props;
  const inputRef = useRef<HTMLInputElement>(null);
  const [searching, setSearching] = useState(false);
  const [query, setQuery] = useState('');
  const selected = options.find((entry) => entry.id === value);
  const results = useMemo(() => {
    const term = query.trim().toLowerCase();
    return options.filter((entry) => entry.name.toLowerCase().includes(term));
  }, [options, query]);

  function closeSearch() {
    setSearching(false);
    setQuery('');
  }

  function choose(entry: Entry) {
    onChange(entry.id);
    closeSearch();
  }

  return (
    <div
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) {
          closeSearch();
        }
      }}
      onFocus={(event) => {
        if (event.target === inputRef.current) {
          setSearching(true);
        }
      }}
    >
      <Input
        ref={inputRef}
        aria-label="Поиск по каталогу узла"
        alwaysUpdate
        fluid
        placeholder={selected?.name ?? 'Найти товар'}
        value={searching ? query : (selected?.name ?? '')}
        onChange={setQuery}
        onEnter={() => {
          if (searching && results[0]) {
            choose(results[0]);
          }
        }}
      />
      {searching && (
        <Box
          mt={0.5}
          height={Math.min(options.length, 5) * 1.8}
          style={{ overflowY: 'auto' }}
        >
          {results.length ? (
            results.map((entry) => (
              <Button
                key={entry.id}
                fluid
                compact
                selected={entry.id === value}
                onClick={() => choose(entry)}
              >
                {entry.name}
              </Button>
            ))
          ) : (
            <Box color="label">
              <span role="status">По вашему запросу ничего не найдено</span>
            </Box>
          )}
        </Box>
      )}
    </div>
  );
}
