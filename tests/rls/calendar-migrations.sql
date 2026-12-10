-- Run on a local database with the full migration chain applied.
begin;

insert into auth.users(id, email) values
  ('b3953666-3c99-4590-88dd-7d2b8db60b01', 'calendar-owner@example.test'),
  ('b3953666-3c99-4590-88dd-7d2b8db60b02', 'calendar-other@example.test');

set local role authenticated;
select set_config('request.jwt.claim.sub', 'b3953666-3c99-4590-88dd-7d2b8db60b02', true);
insert into public.inbox_items(id, title) values
  ('333f3478-24b0-4cd2-b4e8-8c74abbb9711', 'Other user inbox');

select set_config('request.jwt.claim.sub', 'b3953666-3c99-4590-88dd-7d2b8db60b01', true);
do $$
declare
  own_inbox uuid;
  other_inbox constant uuid := '333f3478-24b0-4cd2-b4e8-8c74abbb9711';
  converted_event uuid;
  native_event uuid;
  project_id uuid;
  timed_action uuid;
begin
  insert into public.inbox_items(title, description) values ('Convert me', 'Inbox context')
    returning id into own_inbox;

  begin
    perform public.convert_inbox_to_calendar_event(own_inbox, null);
    raise exception 'Conversion accepted a missing event date';
  exception when not_null_violation then
    null;
  end;
  if (select status from public.inbox_items where id = own_inbox) is distinct from 'UNREVIEWED' then
    raise exception 'A failed conversion changed the Inbox status';
  end if;

  begin
    insert into public.calendar_events(title, event_date, is_all_day, source_inbox_item_id)
      values ('Cross-owner source', date '2026-12-11', true, other_inbox);
    raise exception 'Calendar accepted another user''s Inbox source';
  exception when insufficient_privilege then
    null;
  end;

  converted_event := public.convert_inbox_to_calendar_event(own_inbox, date '2026-12-11');
  if public.convert_inbox_to_calendar_event(own_inbox, date '2026-12-12') is distinct from converted_event then
    raise exception 'Retry did not return the existing event';
  end if;
  if not exists (
    select 1 from public.calendar_events
    where id = converted_event and source_inbox_item_id = own_inbox
      and title = 'Convert me' and description = 'Inbox context'
      and event_date = date '2026-12-11' and is_all_day and category = 'GENERAL'
  ) or not exists (
    select 1 from public.inbox_items where id = own_inbox and status = 'ARCHIVED' and reviewed_at is not null
  ) then
    raise exception 'The converted event or archived Inbox is incomplete';
  end if;

  insert into public.calendar_events(id, title, event_date, start_time, end_time, category, location)
    values ('333f3478-24b0-4cd2-b4e8-8c74abbb9722', 'Native appointment',
      date '2026-12-11', time '09:00', time '10:00', 'APPOINTMENT', 'Office')
    returning id into native_event;

  begin
    update public.calendar_events set source_inbox_item_id = other_inbox where id = native_event;
    raise exception 'Calendar update accepted another user''s Inbox source';
  exception when insufficient_privilege then
    null;
  end;
  update public.calendar_events set location = 'New office' where id = native_event;
  if not exists (
    select 1 from public.calendar_events where id = native_event and category = 'APPOINTMENT' and location = 'New office'
  ) then
    raise exception 'Native event metadata was not preserved';
  end if;

  project_id := public.create_project_plan(
    p_title := 'Shared planning', p_stage_titles := '["First stage"]', p_first_action_title := 'First action'
  );
  select next_action_id into timed_action from public.projects where id = project_id;
  if timed_action is null then raise exception 'Planning did not create the first action'; end if;

  update public.action_items
    set scheduled_date = date '2026-12-11', scheduled_time = time '09:00',
      scheduled_end_time = time '10:00', due_date = date '2026-12-20'
    where id = timed_action;
  perform public.add_core_action_to_today(timed_action, date '2026-12-11', true);
  perform public.reschedule_action(timed_action, date '2026-12-12', time '11:00', 'Moved in native calendar');
  if not exists (
    select 1 from public.action_items where id = timed_action
      and scheduled_date = date '2026-12-12' and scheduled_time = time '11:00' and not is_all_day
      and scheduled_end_time is null and due_date = date '2026-12-20'
  ) or not exists (
    select 1 from public.daily_plan_actions a join public.daily_plans p on p.id = a.daily_plan_id
    where a.action_item_id = timed_action and a.is_core and p.plan_date = date '2026-12-12'
  ) or not exists (
    select 1 from public.action_schedule_changes
    where action_item_id = timed_action and previous_date = date '2026-12-11'
      and new_date = date '2026-12-12' and reason = 'Moved in native calendar'
  ) then
    raise exception 'Native rescheduling did not preserve the due date, Today, or change history';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', 'b3953666-3c99-4590-88dd-7d2b8db60b02', true);
do $$
begin
  if exists (select 1 from public.calendar_events) then
    raise exception 'Calendar RLS exposed another user''s events';
  end if;
  delete from public.calendar_events where id = '333f3478-24b0-4cd2-b4e8-8c74abbb9722';
  if found then raise exception 'Calendar RLS allowed a cross-user delete'; end if;
end;
$$;

select set_config('request.jwt.claim.sub', 'b3953666-3c99-4590-88dd-7d2b8db60b01', true);
do $$
begin
  delete from public.calendar_events where id = '333f3478-24b0-4cd2-b4e8-8c74abbb9722';
  if not found then raise exception 'Event owner could not delete their event'; end if;
end;
$$;

rollback;
