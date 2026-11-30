import {addDays, compareTasks, dateKey, type Preferences, type Task} from '../../lib/planner';
import type {State} from '../../lib/local-plan';
import {native} from './device-bridge';

export function widgetSnapshot(state: State, now: Date) {
  const preferences = state.entities.find(entity => entity.kind === 'settings')?.data as Preferences | undefined;
  const timezone = preferences?.timezone ?? Intl.DateTimeFormat().resolvedOptions().timeZone;
  const today = dateKey(now, timezone);
  const days = Object.fromEntries(Array.from({length: 8}, (_, offset) => [
    addDays(today, offset),
    {total: 0, tasks: [] as Pick<Task, 'id' | 'title' | 'time'>[]},
  ]));
  const tasks = state.entities
    .filter(entity => entity.kind === 'task')
    .map(entity => entity.data as Task)
    .filter(task => task.date && !task.deletedAt && task.status !== 'done')
    .sort(compareTasks);
  for (const {id, title, date, time} of tasks) {
    if (!date || !days[date]) continue;
    const day = days[date];
    day.total++;
    if (day.tasks.length < 3) day.tasks.push({id, title, time});
  }
  return {timezone, days};
}

export async function refreshWidget(state: State) {
  try {
    await native('writeWidget', {data: JSON.stringify(widgetSnapshot(state, new Date()))});
  } catch {
    // Any widget or provisioning error stays independent of the local plan.
  }
}
