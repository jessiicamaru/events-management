--
-- PostgreSQL database dump
--

\restrict TYEzBt8GBoGA91p8DUVbohMJQLMVyfZWbcMAQbJqaa1UX4lXfmJydItCMISED02

-- Dumped from database version 16.16 (Debian 16.16-1.pgdg13+1)
-- Dumped by pg_dump version 16.16 (Debian 16.16-1.pgdg13+1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

ALTER TABLE IF EXISTS ONLY public."UserAiSettings" DROP CONSTRAINT IF EXISTS "FK_UserAiSettings_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."SquadXpGrants" DROP CONSTRAINT IF EXISTS "FK_SquadXpGrants_Squads_SquadId";
ALTER TABLE IF EXISTS ONLY public."SquadMembers" DROP CONSTRAINT IF EXISTS "FK_SquadMembers_Squads_SquadId";
ALTER TABLE IF EXISTS ONLY public."SquadMembers" DROP CONSTRAINT IF EXISTS "FK_SquadMembers_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."SquadEvents" DROP CONSTRAINT IF EXISTS "FK_SquadEvents_Squads_SquadId";
ALTER TABLE IF EXISTS ONLY public."SquadEventTasks" DROP CONSTRAINT IF EXISTS "FK_SquadEventTasks_SquadEvents_SquadEventId";
ALTER TABLE IF EXISTS ONLY public."SquadEventTaskChecks" DROP CONSTRAINT IF EXISTS "FK_SquadEventTaskChecks_SquadEventTasks_SquadEventTaskId";
ALTER TABLE IF EXISTS ONLY public."SquadEventCheckIns" DROP CONSTRAINT IF EXISTS "FK_SquadEventCheckIns_SquadEvents_SquadEventId";
ALTER TABLE IF EXISTS ONLY public."SquadChatMessages" DROP CONSTRAINT IF EXISTS "FK_SquadChatMessages_Squads_SquadId";
ALTER TABLE IF EXISTS ONLY public."SquadChatMessages" DROP CONSTRAINT IF EXISTS "FK_SquadChatMessages_AspNetUsers_SenderUserId";
ALTER TABLE IF EXISTS ONLY public."Habits" DROP CONSTRAINT IF EXISTS "FK_Habits_EventCategories_CategoryId";
ALTER TABLE IF EXISTS ONLY public."Habits" DROP CONSTRAINT IF EXISTS "FK_Habits_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."HabitTasks" DROP CONSTRAINT IF EXISTS "FK_HabitTasks_Habits_HabitId";
ALTER TABLE IF EXISTS ONLY public."GoogleCalendarSyncCaches" DROP CONSTRAINT IF EXISTS "FK_GoogleCalendarSyncCaches_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."GoogleCalendarOutboxes" DROP CONSTRAINT IF EXISTS "FK_GoogleCalendarOutboxes_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."GoogleCalendarChannels" DROP CONSTRAINT IF EXISTS "FK_GoogleCalendarChannels_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."Events" DROP CONSTRAINT IF EXISTS "FK_Events_Events_ParentEventId";
ALTER TABLE IF EXISTS ONLY public."Events" DROP CONSTRAINT IF EXISTS "FK_Events_EventCategories_CategoryId";
ALTER TABLE IF EXISTS ONLY public."Events" DROP CONSTRAINT IF EXISTS "FK_Events_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."EventTasks" DROP CONSTRAINT IF EXISTS "FK_EventTasks_Events_EventId";
ALTER TABLE IF EXISTS ONLY public."EventCategories" DROP CONSTRAINT IF EXISTS "FK_EventCategories_Squads_SquadId";
ALTER TABLE IF EXISTS ONLY public."EventCategories" DROP CONSTRAINT IF EXISTS "FK_EventCategories_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."AssistantProposals" DROP CONSTRAINT IF EXISTS "FK_AssistantProposals_AssistantConversations_ConversationId";
ALTER TABLE IF EXISTS ONLY public."AssistantMessages" DROP CONSTRAINT IF EXISTS "FK_AssistantMessages_AssistantConversations_ConversationId";
ALTER TABLE IF EXISTS ONLY public."AssistantConversations" DROP CONSTRAINT IF EXISTS "FK_AssistantConversations_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."AspNetUserTokens" DROP CONSTRAINT IF EXISTS "FK_AspNetUserTokens_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."AspNetUserRoles" DROP CONSTRAINT IF EXISTS "FK_AspNetUserRoles_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."AspNetUserRoles" DROP CONSTRAINT IF EXISTS "FK_AspNetUserRoles_AspNetRoles_RoleId";
ALTER TABLE IF EXISTS ONLY public."AspNetUserLogins" DROP CONSTRAINT IF EXISTS "FK_AspNetUserLogins_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."AspNetUserClaims" DROP CONSTRAINT IF EXISTS "FK_AspNetUserClaims_AspNetUsers_UserId";
ALTER TABLE IF EXISTS ONLY public."AspNetRoleClaims" DROP CONSTRAINT IF EXISTS "FK_AspNetRoleClaims_AspNetRoles_RoleId";
DROP INDEX IF EXISTS public."UserNameIndex";
DROP INDEX IF EXISTS public."UX_SquadEventTaskChecks_Task_User_Date";
DROP INDEX IF EXISTS public."UX_SquadEventCheckIns_Event_User_Date";
DROP INDEX IF EXISTS public."UX_Events_ParentEventId_ExceptionMinute";
DROP INDEX IF EXISTS public."RoleNameIndex";
DROP INDEX IF EXISTS public."IX_SquadXpGrants_UserId_Source";
DROP INDEX IF EXISTS public."IX_SquadXpGrants_SquadId_UserId_Source";
DROP INDEX IF EXISTS public."IX_SquadMembers_UserId";
DROP INDEX IF EXISTS public."IX_SquadEvents_SquadId_StartTime";
DROP INDEX IF EXISTS public."IX_SquadEventTasks_SquadEventId";
DROP INDEX IF EXISTS public."IX_SquadChatMessages_SquadId";
DROP INDEX IF EXISTS public."IX_SquadChatMessages_SenderUserId";
DROP INDEX IF EXISTS public."IX_Habits_UserId";
DROP INDEX IF EXISTS public."IX_Habits_CategoryId";
DROP INDEX IF EXISTS public."IX_HabitTasks_HabitId";
DROP INDEX IF EXISTS public."IX_GoogleCalendarSyncCaches_UserId";
DROP INDEX IF EXISTS public."IX_GoogleCalendarOutboxes_UserId";
DROP INDEX IF EXISTS public."IX_GoogleCalendarChannels_UserId";
DROP INDEX IF EXISTS public."IX_Events_UserId";
DROP INDEX IF EXISTS public."IX_Events_ParentEventId";
DROP INDEX IF EXISTS public."IX_Events_CategoryId";
DROP INDEX IF EXISTS public."IX_EventTasks_EventId";
DROP INDEX IF EXISTS public."IX_EventCategories_UserId";
DROP INDEX IF EXISTS public."IX_EventCategories_SquadId";
DROP INDEX IF EXISTS public."IX_AssistantProposals_ConversationId";
DROP INDEX IF EXISTS public."IX_AssistantMessages_ConversationId_Sequence";
DROP INDEX IF EXISTS public."IX_AssistantConversations_UserId_UpdatedAt";
DROP INDEX IF EXISTS public."IX_AspNetUserRoles_RoleId";
DROP INDEX IF EXISTS public."IX_AspNetUserLogins_UserId";
DROP INDEX IF EXISTS public."IX_AspNetUserClaims_UserId";
DROP INDEX IF EXISTS public."IX_AspNetRoleClaims_RoleId";
DROP INDEX IF EXISTS public."EmailIndex";
ALTER TABLE IF EXISTS ONLY public."__EFMigrationsHistory" DROP CONSTRAINT IF EXISTS "PK___EFMigrationsHistory";
ALTER TABLE IF EXISTS ONLY public."UserAiSettings" DROP CONSTRAINT IF EXISTS "PK_UserAiSettings";
ALTER TABLE IF EXISTS ONLY public."Squads" DROP CONSTRAINT IF EXISTS "PK_Squads";
ALTER TABLE IF EXISTS ONLY public."SquadXpGrants" DROP CONSTRAINT IF EXISTS "PK_SquadXpGrants";
ALTER TABLE IF EXISTS ONLY public."SquadMembers" DROP CONSTRAINT IF EXISTS "PK_SquadMembers";
ALTER TABLE IF EXISTS ONLY public."SquadEvents" DROP CONSTRAINT IF EXISTS "PK_SquadEvents";
ALTER TABLE IF EXISTS ONLY public."SquadEventTasks" DROP CONSTRAINT IF EXISTS "PK_SquadEventTasks";
ALTER TABLE IF EXISTS ONLY public."SquadEventTaskChecks" DROP CONSTRAINT IF EXISTS "PK_SquadEventTaskChecks";
ALTER TABLE IF EXISTS ONLY public."SquadEventCheckIns" DROP CONSTRAINT IF EXISTS "PK_SquadEventCheckIns";
ALTER TABLE IF EXISTS ONLY public."SquadChatMessages" DROP CONSTRAINT IF EXISTS "PK_SquadChatMessages";
ALTER TABLE IF EXISTS ONLY public."Habits" DROP CONSTRAINT IF EXISTS "PK_Habits";
ALTER TABLE IF EXISTS ONLY public."HabitTasks" DROP CONSTRAINT IF EXISTS "PK_HabitTasks";
ALTER TABLE IF EXISTS ONLY public."GoogleCalendarSyncCaches" DROP CONSTRAINT IF EXISTS "PK_GoogleCalendarSyncCaches";
ALTER TABLE IF EXISTS ONLY public."GoogleCalendarOutboxes" DROP CONSTRAINT IF EXISTS "PK_GoogleCalendarOutboxes";
ALTER TABLE IF EXISTS ONLY public."GoogleCalendarChannels" DROP CONSTRAINT IF EXISTS "PK_GoogleCalendarChannels";
ALTER TABLE IF EXISTS ONLY public."Events" DROP CONSTRAINT IF EXISTS "PK_Events";
ALTER TABLE IF EXISTS ONLY public."EventTasks" DROP CONSTRAINT IF EXISTS "PK_EventTasks";
ALTER TABLE IF EXISTS ONLY public."EventCategories" DROP CONSTRAINT IF EXISTS "PK_EventCategories";
ALTER TABLE IF EXISTS ONLY public."AssistantProposals" DROP CONSTRAINT IF EXISTS "PK_AssistantProposals";
ALTER TABLE IF EXISTS ONLY public."AssistantMessages" DROP CONSTRAINT IF EXISTS "PK_AssistantMessages";
ALTER TABLE IF EXISTS ONLY public."AssistantConversations" DROP CONSTRAINT IF EXISTS "PK_AssistantConversations";
ALTER TABLE IF EXISTS ONLY public."AspNetUsers" DROP CONSTRAINT IF EXISTS "PK_AspNetUsers";
ALTER TABLE IF EXISTS ONLY public."AspNetUserTokens" DROP CONSTRAINT IF EXISTS "PK_AspNetUserTokens";
ALTER TABLE IF EXISTS ONLY public."AspNetUserRoles" DROP CONSTRAINT IF EXISTS "PK_AspNetUserRoles";
ALTER TABLE IF EXISTS ONLY public."AspNetUserLogins" DROP CONSTRAINT IF EXISTS "PK_AspNetUserLogins";
ALTER TABLE IF EXISTS ONLY public."AspNetUserClaims" DROP CONSTRAINT IF EXISTS "PK_AspNetUserClaims";
ALTER TABLE IF EXISTS ONLY public."AspNetRoles" DROP CONSTRAINT IF EXISTS "PK_AspNetRoles";
ALTER TABLE IF EXISTS ONLY public."AspNetRoleClaims" DROP CONSTRAINT IF EXISTS "PK_AspNetRoleClaims";
DROP TABLE IF EXISTS public."__EFMigrationsHistory";
DROP TABLE IF EXISTS public."UserAiSettings";
DROP TABLE IF EXISTS public."Squads";
DROP TABLE IF EXISTS public."SquadXpGrants";
DROP TABLE IF EXISTS public."SquadMembers";
DROP TABLE IF EXISTS public."SquadEvents";
DROP TABLE IF EXISTS public."SquadEventTasks";
DROP TABLE IF EXISTS public."SquadEventTaskChecks";
DROP TABLE IF EXISTS public."SquadEventCheckIns";
DROP TABLE IF EXISTS public."SquadChatMessages";
DROP TABLE IF EXISTS public."Habits";
DROP TABLE IF EXISTS public."HabitTasks";
DROP TABLE IF EXISTS public."GoogleCalendarSyncCaches";
DROP TABLE IF EXISTS public."GoogleCalendarOutboxes";
DROP TABLE IF EXISTS public."GoogleCalendarChannels";
DROP TABLE IF EXISTS public."Events";
DROP TABLE IF EXISTS public."EventTasks";
DROP TABLE IF EXISTS public."EventCategories";
DROP TABLE IF EXISTS public."AssistantProposals";
DROP TABLE IF EXISTS public."AssistantMessages";
DROP TABLE IF EXISTS public."AssistantConversations";
DROP TABLE IF EXISTS public."AspNetUsers";
DROP TABLE IF EXISTS public."AspNetUserTokens";
DROP TABLE IF EXISTS public."AspNetUserRoles";
DROP TABLE IF EXISTS public."AspNetUserLogins";
DROP TABLE IF EXISTS public."AspNetUserClaims";
DROP TABLE IF EXISTS public."AspNetRoles";
DROP TABLE IF EXISTS public."AspNetRoleClaims";
SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: AspNetRoleClaims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetRoleClaims" (
    "Id" integer NOT NULL,
    "RoleId" text NOT NULL,
    "ClaimType" text,
    "ClaimValue" text
);


--
-- Name: AspNetRoleClaims_Id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public."AspNetRoleClaims" ALTER COLUMN "Id" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."AspNetRoleClaims_Id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: AspNetRoles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetRoles" (
    "Id" text NOT NULL,
    "Name" character varying(256),
    "NormalizedName" character varying(256),
    "ConcurrencyStamp" text
);


--
-- Name: AspNetUserClaims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetUserClaims" (
    "Id" integer NOT NULL,
    "UserId" text NOT NULL,
    "ClaimType" text,
    "ClaimValue" text
);


--
-- Name: AspNetUserClaims_Id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public."AspNetUserClaims" ALTER COLUMN "Id" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."AspNetUserClaims_Id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: AspNetUserLogins; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetUserLogins" (
    "LoginProvider" text NOT NULL,
    "ProviderKey" text NOT NULL,
    "ProviderDisplayName" text,
    "UserId" text NOT NULL
);


--
-- Name: AspNetUserRoles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetUserRoles" (
    "UserId" text NOT NULL,
    "RoleId" text NOT NULL
);


--
-- Name: AspNetUserTokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetUserTokens" (
    "UserId" text NOT NULL,
    "LoginProvider" text NOT NULL,
    "Name" text NOT NULL,
    "Value" text
);


--
-- Name: AspNetUsers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AspNetUsers" (
    "Id" text NOT NULL,
    "TotalXP" integer NOT NULL,
    "CurrentLevel" integer NOT NULL,
    "UnlockedEmojis" text[] NOT NULL,
    "AvatarBorderColor" text NOT NULL,
    "UserName" character varying(256),
    "NormalizedUserName" character varying(256),
    "Email" character varying(256),
    "NormalizedEmail" character varying(256),
    "EmailConfirmed" boolean NOT NULL,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean NOT NULL,
    "TwoFactorEnabled" boolean NOT NULL,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean NOT NULL,
    "AccessFailedCount" integer NOT NULL,
    "Avatar" text,
    "Bio" text,
    "DisplayName" text,
    "DateOfBirth" timestamp with time zone,
    "Gender" text,
    "GoogleEmail" text,
    "GoogleRefreshToken" text
);


--
-- Name: AssistantConversations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AssistantConversations" (
    "Id" uuid NOT NULL,
    "UserId" text NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "UpdatedAt" timestamp with time zone NOT NULL
);


--
-- Name: AssistantMessages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AssistantMessages" (
    "Id" uuid NOT NULL,
    "ConversationId" uuid NOT NULL,
    "Sequence" integer NOT NULL,
    "Role" character varying(16) NOT NULL,
    "Content" text,
    "ToolCallsJson" text,
    "ToolCallId" character varying(128),
    "ToolName" character varying(64),
    "ProviderData" text,
    "CreatedAt" timestamp with time zone NOT NULL
);


--
-- Name: AssistantProposals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AssistantProposals" (
    "Id" uuid NOT NULL,
    "UserId" text NOT NULL,
    "ConversationId" uuid NOT NULL,
    "ToolCallId" character varying(128) NOT NULL,
    "PayloadJson" text NOT NULL,
    "Status" character varying(16) NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "ResolvedAt" timestamp with time zone,
    "CreatedEventId" uuid,
    "CreatedHabitId" uuid,
    "ChangedEventId" uuid,
    "Kind" character varying(16) DEFAULT 'create'::character varying NOT NULL
);


--
-- Name: EventCategories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."EventCategories" (
    "Id" uuid NOT NULL,
    "Name" character varying(100) NOT NULL,
    "ColorPreset" text NOT NULL,
    "UserId" text,
    "SquadId" uuid,
    "CreatedAt" timestamp with time zone NOT NULL
);


--
-- Name: EventTasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."EventTasks" (
    "Id" uuid NOT NULL,
    "EventId" uuid NOT NULL,
    "Title" character varying(200) NOT NULL,
    "Description" text,
    "Order" integer NOT NULL,
    "Priority" integer NOT NULL,
    "EstimatedMinutes" integer,
    "IsCompleted" boolean NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL
);


--
-- Name: Events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Events" (
    "Id" uuid NOT NULL,
    "Title" character varying(200) NOT NULL,
    "StartTime" timestamp with time zone NOT NULL,
    "EndTime" timestamp with time zone NOT NULL,
    "HabitId" text NOT NULL,
    "IsCompleted" boolean NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "ActualDuration" interval,
    "TargetDuration" interval DEFAULT '00:00:00'::interval NOT NULL,
    "UserId" text,
    "CategoryId" uuid,
    "GoogleEventId" text,
    "ExceptionDate" timestamp with time zone,
    "ParentEventId" uuid,
    "RecurrenceExceptionDates" text,
    "RecurrenceRule" text,
    "AwardedXp" integer DEFAULT 0 NOT NULL,
    "ReminderMinutesBefore" integer[] DEFAULT '{}'::integer[] NOT NULL
);


--
-- Name: GoogleCalendarChannels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."GoogleCalendarChannels" (
    "Id" text NOT NULL,
    "ResourceId" text NOT NULL,
    "UserId" text NOT NULL,
    "Expiration" timestamp with time zone NOT NULL
);


--
-- Name: GoogleCalendarOutboxes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."GoogleCalendarOutboxes" (
    "Id" uuid NOT NULL,
    "UserId" text NOT NULL,
    "EventId" uuid NOT NULL,
    "GoogleEventId" text,
    "Action" text NOT NULL,
    "Payload" text NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "ProcessedAt" timestamp with time zone,
    "Error" text,
    "RetryCount" integer NOT NULL
);


--
-- Name: GoogleCalendarSyncCaches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."GoogleCalendarSyncCaches" (
    "Id" uuid NOT NULL,
    "UserId" text NOT NULL,
    "SyncedFrom" timestamp with time zone NOT NULL,
    "SyncedTo" timestamp with time zone NOT NULL,
    "LastSyncedAt" timestamp with time zone NOT NULL
);


--
-- Name: HabitTasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."HabitTasks" (
    "Id" uuid NOT NULL,
    "HabitId" uuid NOT NULL,
    "Title" character varying(200) NOT NULL,
    "Description" text,
    "Order" integer NOT NULL,
    "Priority" integer NOT NULL,
    "EstimatedMinutes" integer,
    "CreatedAt" timestamp with time zone NOT NULL
);


--
-- Name: Habits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Habits" (
    "Id" uuid NOT NULL,
    "Name" character varying(200) NOT NULL,
    "TargetDays" integer[] NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "CurrentStreak" integer DEFAULT 0 NOT NULL,
    "LongestStreak" integer DEFAULT 0 NOT NULL,
    "UserId" text,
    "CategoryId" uuid
);


--
-- Name: SquadChatMessages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadChatMessages" (
    "Id" uuid NOT NULL,
    "SquadId" uuid NOT NULL,
    "SenderUserId" text,
    "Message" character varying(2000) NOT NULL,
    "SentAt" timestamp with time zone NOT NULL,
    "IsSystemMessage" boolean NOT NULL
);


--
-- Name: SquadEventCheckIns; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadEventCheckIns" (
    "Id" uuid NOT NULL,
    "SquadEventId" uuid NOT NULL,
    "UserId" text NOT NULL,
    "OccurrenceDate" date NOT NULL,
    "CompletedAt" timestamp with time zone NOT NULL,
    "AwardedXp" integer NOT NULL
);


--
-- Name: SquadEventTaskChecks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadEventTaskChecks" (
    "Id" uuid NOT NULL,
    "SquadEventTaskId" uuid NOT NULL,
    "UserId" text NOT NULL,
    "OccurrenceDate" date NOT NULL,
    "CheckedAt" timestamp with time zone NOT NULL
);


--
-- Name: SquadEventTasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadEventTasks" (
    "Id" uuid NOT NULL,
    "SquadEventId" uuid NOT NULL,
    "Title" character varying(200) NOT NULL,
    "Description" text,
    "Priority" integer NOT NULL,
    "EstimatedMinutes" integer,
    "Order" integer NOT NULL
);


--
-- Name: SquadEvents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadEvents" (
    "Id" uuid NOT NULL,
    "SquadId" uuid NOT NULL,
    "CreatedByUserId" text NOT NULL,
    "Title" character varying(100) NOT NULL,
    "StartTime" timestamp with time zone NOT NULL,
    "EndTime" timestamp with time zone NOT NULL,
    "RecurrenceRule" text,
    "RecurrenceExceptionDates" text,
    "CategoryId" uuid,
    "ReminderMinutesBefore" integer[] NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "UpdatedAt" timestamp with time zone NOT NULL
);


--
-- Name: SquadMembers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadMembers" (
    "SquadId" uuid NOT NULL,
    "UserId" text NOT NULL,
    "Role" text NOT NULL,
    "JoinedAt" timestamp with time zone NOT NULL,
    "IsApproved" boolean DEFAULT false NOT NULL,
    "IsMuted" boolean DEFAULT false NOT NULL,
    "Nickname" text,
    "XpContributionEnabled" boolean DEFAULT false NOT NULL
);


--
-- Name: SquadXpGrants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SquadXpGrants" (
    "Id" uuid NOT NULL,
    "SquadId" uuid NOT NULL,
    "UserId" text NOT NULL,
    "Source" character varying(100) NOT NULL,
    "Xp" integer NOT NULL,
    "GrantedAt" timestamp with time zone NOT NULL
);


--
-- Name: Squads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Squads" (
    "Id" uuid NOT NULL,
    "Name" text NOT NULL,
    "RequireApproval" boolean NOT NULL,
    "TotalSquadXP" integer NOT NULL,
    "UnlockedHeatmapColor" text NOT NULL,
    "CreatedAt" timestamp with time zone NOT NULL,
    "MaxMembers" integer DEFAULT 0 NOT NULL
);


--
-- Name: UserAiSettings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."UserAiSettings" (
    "UserId" text NOT NULL,
    "AssistantEnabled" boolean NOT NULL,
    "AlwaysConfirm" boolean NOT NULL,
    "ConsentedAt" timestamp with time zone,
    "UpdatedAt" timestamp with time zone NOT NULL
);


--
-- Name: __EFMigrationsHistory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."__EFMigrationsHistory" (
    "MigrationId" character varying(150) NOT NULL,
    "ProductVersion" character varying(32) NOT NULL
);


--
-- Data for Name: AspNetRoleClaims; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetRoleClaims" ("Id", "RoleId", "ClaimType", "ClaimValue") FROM stdin;
\.


--
-- Data for Name: AspNetRoles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetRoles" ("Id", "Name", "NormalizedName", "ConcurrencyStamp") FROM stdin;
\.


--
-- Data for Name: AspNetUserClaims; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetUserClaims" ("Id", "UserId", "ClaimType", "ClaimValue") FROM stdin;
\.


--
-- Data for Name: AspNetUserLogins; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetUserLogins" ("LoginProvider", "ProviderKey", "ProviderDisplayName", "UserId") FROM stdin;
\.


--
-- Data for Name: AspNetUserRoles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetUserRoles" ("UserId", "RoleId") FROM stdin;
\.


--
-- Data for Name: AspNetUserTokens; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetUserTokens" ("UserId", "LoginProvider", "Name", "Value") FROM stdin;
\.


--
-- Data for Name: AspNetUsers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AspNetUsers" ("Id", "TotalXP", "CurrentLevel", "UnlockedEmojis", "AvatarBorderColor", "UserName", "NormalizedUserName", "Email", "NormalizedEmail", "EmailConfirmed", "PasswordHash", "SecurityStamp", "ConcurrencyStamp", "PhoneNumber", "PhoneNumberConfirmed", "TwoFactorEnabled", "LockoutEnd", "LockoutEnabled", "AccessFailedCount", "Avatar", "Bio", "DisplayName", "DateOfBirth", "Gender", "GoogleEmail", "GoogleRefreshToken") FROM stdin;
3bf4db53-d0ef-4916-b103-23e2a6a0832d	0	1	{🔥,👍,👏}	#cccccc	demo2@example.com	DEMO2@EXAMPLE.COM	demo2@example.com	DEMO2@EXAMPLE.COM	f	AQAAAAIAAYagAAAAEC45YXMF46/svNVs5TV3wwedLIlKozWr3H6xKVRjiylg2fcDS3HAapF1qSJiI51JnA==	KTQJIWOFOJJEIVIT54GNCTV4L6RHPXQW	20e5b7d0-9539-4143-8ed6-d9d7d3cce987	\N	f	f	\N	t	0	\N	\N	Quốc Huy	\N	\N	\N	\N
4dd5113e-b490-4848-9e53-d085cce6b409	0	1	{🔥,👍,👏}	#cccccc	demo3@example.com	DEMO3@EXAMPLE.COM	demo3@example.com	DEMO3@EXAMPLE.COM	f	AQAAAAIAAYagAAAAEMNEb5R26N+egRGrd2PTD4VXCaXpCuMs7RkP2YZIfZkV2ry3lv/dmwS3Cr4Eb5PBYQ==	LOZRHD4UPGJKG5ZK27KBYNYNC2CBVE3P	726f347d-6853-4be9-a8ec-61b92383a0bb	\N	f	f	\N	t	0	\N	\N	Thu Hà	\N	\N	\N	\N
d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	4554	7	{🔥,👍,👏}	#cccccc	demo@example.com	DEMO@EXAMPLE.COM	demo@example.com	DEMO@EXAMPLE.COM	f	AQAAAAIAAYagAAAAEHWBF0CZwtsfl1H6inw50zAuArgFFRatZh5Mbc7lUnDIdp9rIDfRCvZ0cMibjnhBKQ==	AWUUI42CK5JI2AHBR6KBRB5GTH5NLMSF	9011efe1-a2b1-4d6d-bbc9-87f8c79ce495	\N	f	f	\N	t	0	\N	\N	Minh Anh	\N	\N	\N	\N
\.


--
-- Data for Name: AssistantConversations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AssistantConversations" ("Id", "UserId", "CreatedAt", "UpdatedAt") FROM stdin;
\.


--
-- Data for Name: AssistantMessages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AssistantMessages" ("Id", "ConversationId", "Sequence", "Role", "Content", "ToolCallsJson", "ToolCallId", "ToolName", "ProviderData", "CreatedAt") FROM stdin;
\.


--
-- Data for Name: AssistantProposals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AssistantProposals" ("Id", "UserId", "ConversationId", "ToolCallId", "PayloadJson", "Status", "CreatedAt", "ResolvedAt", "CreatedEventId", "CreatedHabitId", "ChangedEventId", "Kind") FROM stdin;
\.


--
-- Data for Name: EventCategories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."EventCategories" ("Id", "Name", "ColorPreset", "UserId", "SquadId", "CreatedAt") FROM stdin;
5eed00c0-0000-4000-8000-000000000001	Sức khoẻ	Green	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	\N	2026-10-31 00:00:00+00
5eed00c0-0000-4000-8000-000000000002	Học tập	Blue	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	\N	2026-10-31 00:00:00+00
5eed00c0-0000-4000-8000-000000000003	Công việc	Orange	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	\N	2026-10-31 00:00:00+00
5eed00c0-0000-4000-8000-000000000004	Phát triển bản thân	Violet	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	\N	2026-10-31 00:00:00+00
5eed00c0-0000-4000-8000-000000000005	Cá nhân	Rose	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	\N	2026-10-31 00:00:00+00
\.


--
-- Data for Name: EventTasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."EventTasks" ("Id", "EventId", "Title", "Description", "Order", "Priority", "EstimatedMinutes", "IsCompleted", "CreatedAt") FROM stdin;
5eed00f0-0000-4000-8000-000000000001	5eed00e0-0000-4000-8000-000000000001	Khởi động	\N	0	1	5	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000002	5eed00e0-0000-4000-8000-000000000001	Chạy 5 km	\N	1	1	30	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000003	5eed00e0-0000-4000-8000-000000000001	Giãn cơ	\N	2	1	5	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000004	5eed00e0-0000-4000-8000-000000000002	Từ vựng Cambridge 16	\N	0	1	15	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000005	5eed00e0-0000-4000-8000-000000000002	Listening section 3–4	\N	1	1	15	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000006	5eed00e0-0000-4000-8000-000000000002	Speaking part 2	\N	2	1	15	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000007	5eed00e0-0000-4000-8000-000000000004	Review pull request	\N	0	1	20	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000008	5eed00e0-0000-4000-8000-000000000004	Làm tính năng	\N	1	1	50	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-000000000009	5eed00e0-0000-4000-8000-000000000004	Viết báo cáo	\N	2	1	20	f	2026-11-01 15:15:00+00
5eed00f0-0000-4000-8000-00000000000a	5eed00e0-0000-4000-8000-000000000006	Khởi động	\N	0	1	10	f	2026-11-16 15:15:00+00
5eed00f0-0000-4000-8000-00000000000b	5eed00e0-0000-4000-8000-000000000006	Bài chính	\N	1	1	40	f	2026-11-16 15:15:00+00
5eed00f0-0000-4000-8000-00000000000c	5eed00e0-0000-4000-8000-000000000006	Cardio	\N	2	1	10	f	2026-11-16 15:15:00+00
5eed00f0-0000-4000-8000-00000000000d	5eed00e0-0000-4000-8000-000000000007	Khởi động	\N	0	1	5	t	2026-11-01 22:00:00+00
5eed00f0-0000-4000-8000-00000000000e	5eed00e0-0000-4000-8000-000000000007	Chạy 5 km	\N	1	1	30	t	2026-11-01 22:00:00+00
5eed00f0-0000-4000-8000-00000000000f	5eed00e0-0000-4000-8000-000000000007	Giãn cơ	\N	2	1	5	t	2026-11-01 22:00:00+00
5eed00f0-0000-4000-8000-000000000010	5eed00e0-0000-4000-8000-000000000008	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-02 12:00:00+00
5eed00f0-0000-4000-8000-000000000011	5eed00e0-0000-4000-8000-000000000008	Listening section 3–4	\N	1	1	15	t	2026-11-02 12:00:00+00
5eed00f0-0000-4000-8000-000000000012	5eed00e0-0000-4000-8000-000000000008	Speaking part 2	\N	2	1	15	t	2026-11-02 12:00:00+00
5eed00f0-0000-4000-8000-000000000013	5eed00e0-0000-4000-8000-00000000000a	Review pull request	\N	0	1	20	t	2026-11-02 01:00:00+00
5eed00f0-0000-4000-8000-000000000014	5eed00e0-0000-4000-8000-00000000000a	Làm tính năng	\N	1	1	50	t	2026-11-02 01:00:00+00
5eed00f0-0000-4000-8000-000000000015	5eed00e0-0000-4000-8000-00000000000a	Viết báo cáo	\N	2	1	20	t	2026-11-02 01:00:00+00
5eed00f0-0000-4000-8000-000000000016	5eed00e0-0000-4000-8000-00000000000b	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-03 12:00:00+00
5eed00f0-0000-4000-8000-000000000017	5eed00e0-0000-4000-8000-00000000000b	Listening section 3–4	\N	1	1	15	t	2026-11-03 12:00:00+00
5eed00f0-0000-4000-8000-000000000018	5eed00e0-0000-4000-8000-00000000000b	Speaking part 2	\N	2	1	15	t	2026-11-03 12:00:00+00
5eed00f0-0000-4000-8000-000000000019	5eed00e0-0000-4000-8000-00000000000c	Khởi động	\N	0	1	5	t	2026-11-03 22:00:00+00
5eed00f0-0000-4000-8000-00000000001a	5eed00e0-0000-4000-8000-00000000000c	Chạy 5 km	\N	1	1	30	t	2026-11-03 22:00:00+00
5eed00f0-0000-4000-8000-00000000001b	5eed00e0-0000-4000-8000-00000000000c	Giãn cơ	\N	2	1	5	t	2026-11-03 22:00:00+00
5eed00f0-0000-4000-8000-00000000001c	5eed00e0-0000-4000-8000-00000000000d	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-04 12:00:00+00
5eed00f0-0000-4000-8000-00000000001d	5eed00e0-0000-4000-8000-00000000000d	Listening section 3–4	\N	1	1	15	t	2026-11-04 12:00:00+00
5eed00f0-0000-4000-8000-00000000001e	5eed00e0-0000-4000-8000-00000000000d	Speaking part 2	\N	2	1	15	f	2026-11-04 12:00:00+00
5eed00f0-0000-4000-8000-00000000001f	5eed00e0-0000-4000-8000-00000000000e	Review pull request	\N	0	1	20	t	2026-11-04 01:00:00+00
5eed00f0-0000-4000-8000-000000000020	5eed00e0-0000-4000-8000-00000000000e	Làm tính năng	\N	1	1	50	t	2026-11-04 01:00:00+00
5eed00f0-0000-4000-8000-000000000021	5eed00e0-0000-4000-8000-00000000000e	Viết báo cáo	\N	2	1	20	t	2026-11-04 01:00:00+00
5eed00f0-0000-4000-8000-000000000022	5eed00e0-0000-4000-8000-00000000000f	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-05 12:00:00+00
5eed00f0-0000-4000-8000-000000000023	5eed00e0-0000-4000-8000-00000000000f	Listening section 3–4	\N	1	1	15	t	2026-11-05 12:00:00+00
5eed00f0-0000-4000-8000-000000000024	5eed00e0-0000-4000-8000-00000000000f	Speaking part 2	\N	2	1	15	f	2026-11-05 12:00:00+00
5eed00f0-0000-4000-8000-000000000025	5eed00e0-0000-4000-8000-000000000011	Từ vựng Cambridge 16	\N	0	1	15	f	2026-11-06 12:00:00+00
5eed00f0-0000-4000-8000-000000000026	5eed00e0-0000-4000-8000-000000000011	Listening section 3–4	\N	1	1	15	t	2026-11-06 12:00:00+00
5eed00f0-0000-4000-8000-000000000027	5eed00e0-0000-4000-8000-000000000011	Speaking part 2	\N	2	1	15	t	2026-11-06 12:00:00+00
5eed00f0-0000-4000-8000-000000000028	5eed00e0-0000-4000-8000-000000000013	Review pull request	\N	0	1	20	t	2026-11-06 01:00:00+00
5eed00f0-0000-4000-8000-000000000029	5eed00e0-0000-4000-8000-000000000013	Làm tính năng	\N	1	1	50	t	2026-11-06 01:00:00+00
5eed00f0-0000-4000-8000-00000000002a	5eed00e0-0000-4000-8000-000000000013	Viết báo cáo	\N	2	1	20	t	2026-11-06 01:00:00+00
5eed00f0-0000-4000-8000-00000000002b	5eed00e0-0000-4000-8000-000000000015	Khởi động	\N	0	1	5	t	2026-11-08 22:00:00+00
5eed00f0-0000-4000-8000-00000000002c	5eed00e0-0000-4000-8000-000000000015	Chạy 5 km	\N	1	1	30	t	2026-11-08 22:00:00+00
5eed00f0-0000-4000-8000-00000000002d	5eed00e0-0000-4000-8000-000000000015	Giãn cơ	\N	2	1	5	t	2026-11-08 22:00:00+00
5eed00f0-0000-4000-8000-00000000002e	5eed00e0-0000-4000-8000-000000000016	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-09 12:00:00+00
5eed00f0-0000-4000-8000-00000000002f	5eed00e0-0000-4000-8000-000000000016	Listening section 3–4	\N	1	1	15	t	2026-11-09 12:00:00+00
5eed00f0-0000-4000-8000-000000000030	5eed00e0-0000-4000-8000-000000000016	Speaking part 2	\N	2	1	15	f	2026-11-09 12:00:00+00
5eed00f0-0000-4000-8000-000000000031	5eed00e0-0000-4000-8000-000000000018	Review pull request	\N	0	1	20	t	2026-11-09 01:00:00+00
5eed00f0-0000-4000-8000-000000000032	5eed00e0-0000-4000-8000-000000000018	Làm tính năng	\N	1	1	50	t	2026-11-09 01:00:00+00
5eed00f0-0000-4000-8000-000000000033	5eed00e0-0000-4000-8000-000000000018	Viết báo cáo	\N	2	1	20	t	2026-11-09 01:00:00+00
5eed00f0-0000-4000-8000-000000000034	5eed00e0-0000-4000-8000-000000000019	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-10 12:00:00+00
5eed00f0-0000-4000-8000-000000000035	5eed00e0-0000-4000-8000-000000000019	Listening section 3–4	\N	1	1	15	t	2026-11-10 12:00:00+00
5eed00f0-0000-4000-8000-000000000036	5eed00e0-0000-4000-8000-000000000019	Speaking part 2	\N	2	1	15	t	2026-11-10 12:00:00+00
5eed00f0-0000-4000-8000-000000000037	5eed00e0-0000-4000-8000-00000000001b	Review pull request	\N	0	1	20	t	2026-11-10 01:00:00+00
5eed00f0-0000-4000-8000-000000000038	5eed00e0-0000-4000-8000-00000000001b	Làm tính năng	\N	1	1	50	t	2026-11-10 01:00:00+00
5eed00f0-0000-4000-8000-000000000039	5eed00e0-0000-4000-8000-00000000001b	Viết báo cáo	\N	2	1	20	t	2026-11-10 01:00:00+00
5eed00f0-0000-4000-8000-00000000003a	5eed00e0-0000-4000-8000-00000000001c	Khởi động	\N	0	1	5	t	2026-11-10 22:00:00+00
5eed00f0-0000-4000-8000-00000000003b	5eed00e0-0000-4000-8000-00000000001c	Chạy 5 km	\N	1	1	30	t	2026-11-10 22:00:00+00
5eed00f0-0000-4000-8000-00000000003c	5eed00e0-0000-4000-8000-00000000001c	Giãn cơ	\N	2	1	5	t	2026-11-10 22:00:00+00
5eed00f0-0000-4000-8000-00000000003d	5eed00e0-0000-4000-8000-00000000001d	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-11 12:00:00+00
5eed00f0-0000-4000-8000-00000000003e	5eed00e0-0000-4000-8000-00000000001d	Listening section 3–4	\N	1	1	15	t	2026-11-11 12:00:00+00
5eed00f0-0000-4000-8000-00000000003f	5eed00e0-0000-4000-8000-00000000001d	Speaking part 2	\N	2	1	15	t	2026-11-11 12:00:00+00
5eed00f0-0000-4000-8000-000000000040	5eed00e0-0000-4000-8000-00000000001f	Review pull request	\N	0	1	20	t	2026-11-11 01:00:00+00
5eed00f0-0000-4000-8000-000000000041	5eed00e0-0000-4000-8000-00000000001f	Làm tính năng	\N	1	1	50	t	2026-11-11 01:00:00+00
5eed00f0-0000-4000-8000-000000000042	5eed00e0-0000-4000-8000-00000000001f	Viết báo cáo	\N	2	1	20	t	2026-11-11 01:00:00+00
5eed00f0-0000-4000-8000-000000000043	5eed00e0-0000-4000-8000-000000000020	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-12 12:00:00+00
5eed00f0-0000-4000-8000-000000000044	5eed00e0-0000-4000-8000-000000000020	Listening section 3–4	\N	1	1	15	t	2026-11-12 12:00:00+00
5eed00f0-0000-4000-8000-000000000045	5eed00e0-0000-4000-8000-000000000020	Speaking part 2	\N	2	1	15	t	2026-11-12 12:00:00+00
5eed00f0-0000-4000-8000-000000000046	5eed00e0-0000-4000-8000-000000000023	Review pull request	\N	0	1	20	t	2026-11-13 01:00:00+00
5eed00f0-0000-4000-8000-000000000047	5eed00e0-0000-4000-8000-000000000023	Làm tính năng	\N	1	1	50	t	2026-11-13 01:00:00+00
5eed00f0-0000-4000-8000-000000000048	5eed00e0-0000-4000-8000-000000000023	Viết báo cáo	\N	2	1	20	t	2026-11-13 01:00:00+00
5eed00f0-0000-4000-8000-000000000049	5eed00e0-0000-4000-8000-000000000024	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-14 12:00:00+00
5eed00f0-0000-4000-8000-00000000004a	5eed00e0-0000-4000-8000-000000000024	Listening section 3–4	\N	1	1	15	t	2026-11-14 12:00:00+00
5eed00f0-0000-4000-8000-00000000004b	5eed00e0-0000-4000-8000-000000000024	Speaking part 2	\N	2	1	15	t	2026-11-14 12:00:00+00
5eed00f0-0000-4000-8000-00000000004c	5eed00e0-0000-4000-8000-000000000025	Khởi động	\N	0	1	5	t	2026-11-15 22:00:00+00
5eed00f0-0000-4000-8000-00000000004d	5eed00e0-0000-4000-8000-000000000025	Chạy 5 km	\N	1	1	30	t	2026-11-15 22:00:00+00
5eed00f0-0000-4000-8000-00000000004e	5eed00e0-0000-4000-8000-000000000025	Giãn cơ	\N	2	1	5	t	2026-11-15 22:00:00+00
5eed00f0-0000-4000-8000-00000000004f	5eed00e0-0000-4000-8000-000000000026	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-16 12:00:00+00
5eed00f0-0000-4000-8000-000000000050	5eed00e0-0000-4000-8000-000000000026	Listening section 3–4	\N	1	1	15	t	2026-11-16 12:00:00+00
5eed00f0-0000-4000-8000-000000000051	5eed00e0-0000-4000-8000-000000000026	Speaking part 2	\N	2	1	15	t	2026-11-16 12:00:00+00
5eed00f0-0000-4000-8000-000000000052	5eed00e0-0000-4000-8000-000000000028	Review pull request	\N	0	1	20	t	2026-11-16 01:00:00+00
5eed00f0-0000-4000-8000-000000000053	5eed00e0-0000-4000-8000-000000000028	Làm tính năng	\N	1	1	50	f	2026-11-16 01:00:00+00
5eed00f0-0000-4000-8000-000000000054	5eed00e0-0000-4000-8000-000000000028	Viết báo cáo	\N	2	1	20	t	2026-11-16 01:00:00+00
5eed00f0-0000-4000-8000-000000000055	5eed00e0-0000-4000-8000-000000000029	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-17 12:00:00+00
5eed00f0-0000-4000-8000-000000000056	5eed00e0-0000-4000-8000-000000000029	Listening section 3–4	\N	1	1	15	t	2026-11-17 12:00:00+00
5eed00f0-0000-4000-8000-000000000057	5eed00e0-0000-4000-8000-000000000029	Speaking part 2	\N	2	1	15	t	2026-11-17 12:00:00+00
5eed00f0-0000-4000-8000-000000000058	5eed00e0-0000-4000-8000-00000000002a	Review pull request	\N	0	1	20	t	2026-11-17 01:00:00+00
5eed00f0-0000-4000-8000-000000000059	5eed00e0-0000-4000-8000-00000000002a	Làm tính năng	\N	1	1	50	t	2026-11-17 01:00:00+00
5eed00f0-0000-4000-8000-00000000005a	5eed00e0-0000-4000-8000-00000000002a	Viết báo cáo	\N	2	1	20	t	2026-11-17 01:00:00+00
5eed00f0-0000-4000-8000-00000000005b	5eed00e0-0000-4000-8000-00000000002b	Khởi động	\N	0	1	10	t	2026-11-17 09:30:00+00
5eed00f0-0000-4000-8000-00000000005c	5eed00e0-0000-4000-8000-00000000002b	Bài chính	\N	1	1	40	t	2026-11-17 09:30:00+00
5eed00f0-0000-4000-8000-00000000005d	5eed00e0-0000-4000-8000-00000000002b	Cardio	\N	2	1	10	t	2026-11-17 09:30:00+00
5eed00f0-0000-4000-8000-00000000005e	5eed00e0-0000-4000-8000-00000000002c	Khởi động	\N	0	1	5	t	2026-11-17 22:00:00+00
5eed00f0-0000-4000-8000-00000000005f	5eed00e0-0000-4000-8000-00000000002c	Chạy 5 km	\N	1	1	30	t	2026-11-17 22:00:00+00
5eed00f0-0000-4000-8000-000000000060	5eed00e0-0000-4000-8000-00000000002c	Giãn cơ	\N	2	1	5	t	2026-11-17 22:00:00+00
5eed00f0-0000-4000-8000-000000000061	5eed00e0-0000-4000-8000-00000000002d	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-18 12:00:00+00
5eed00f0-0000-4000-8000-000000000062	5eed00e0-0000-4000-8000-00000000002d	Listening section 3–4	\N	1	1	15	t	2026-11-18 12:00:00+00
5eed00f0-0000-4000-8000-000000000063	5eed00e0-0000-4000-8000-00000000002d	Speaking part 2	\N	2	1	15	t	2026-11-18 12:00:00+00
5eed00f0-0000-4000-8000-000000000064	5eed00e0-0000-4000-8000-00000000002f	Review pull request	\N	0	1	20	t	2026-11-18 01:00:00+00
5eed00f0-0000-4000-8000-000000000065	5eed00e0-0000-4000-8000-00000000002f	Làm tính năng	\N	1	1	50	t	2026-11-18 01:00:00+00
5eed00f0-0000-4000-8000-000000000066	5eed00e0-0000-4000-8000-00000000002f	Viết báo cáo	\N	2	1	20	t	2026-11-18 01:00:00+00
5eed00f0-0000-4000-8000-000000000067	5eed00e0-0000-4000-8000-000000000030	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-19 12:00:00+00
5eed00f0-0000-4000-8000-000000000068	5eed00e0-0000-4000-8000-000000000030	Listening section 3–4	\N	1	1	15	t	2026-11-19 12:00:00+00
5eed00f0-0000-4000-8000-000000000069	5eed00e0-0000-4000-8000-000000000030	Speaking part 2	\N	2	1	15	t	2026-11-19 12:00:00+00
5eed00f0-0000-4000-8000-00000000006a	5eed00e0-0000-4000-8000-000000000032	Review pull request	\N	0	1	20	t	2026-11-19 01:00:00+00
5eed00f0-0000-4000-8000-00000000006b	5eed00e0-0000-4000-8000-000000000032	Làm tính năng	\N	1	1	50	t	2026-11-19 01:00:00+00
5eed00f0-0000-4000-8000-00000000006c	5eed00e0-0000-4000-8000-000000000032	Viết báo cáo	\N	2	1	20	t	2026-11-19 01:00:00+00
5eed00f0-0000-4000-8000-00000000006d	5eed00e0-0000-4000-8000-000000000033	Khởi động	\N	0	1	10	t	2026-11-19 09:30:00+00
5eed00f0-0000-4000-8000-00000000006e	5eed00e0-0000-4000-8000-000000000033	Bài chính	\N	1	1	40	t	2026-11-19 09:30:00+00
5eed00f0-0000-4000-8000-00000000006f	5eed00e0-0000-4000-8000-000000000033	Cardio	\N	2	1	10	t	2026-11-19 09:30:00+00
5eed00f0-0000-4000-8000-000000000070	5eed00e0-0000-4000-8000-000000000034	Khởi động	\N	0	1	5	t	2026-11-19 22:00:00+00
5eed00f0-0000-4000-8000-000000000071	5eed00e0-0000-4000-8000-000000000034	Chạy 5 km	\N	1	1	30	t	2026-11-19 22:00:00+00
5eed00f0-0000-4000-8000-000000000072	5eed00e0-0000-4000-8000-000000000034	Giãn cơ	\N	2	1	5	t	2026-11-19 22:00:00+00
5eed00f0-0000-4000-8000-000000000073	5eed00e0-0000-4000-8000-000000000035	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-20 12:00:00+00
5eed00f0-0000-4000-8000-000000000074	5eed00e0-0000-4000-8000-000000000035	Listening section 3–4	\N	1	1	15	t	2026-11-20 12:00:00+00
5eed00f0-0000-4000-8000-000000000075	5eed00e0-0000-4000-8000-000000000035	Speaking part 2	\N	2	1	15	t	2026-11-20 12:00:00+00
5eed00f0-0000-4000-8000-000000000076	5eed00e0-0000-4000-8000-000000000036	Review pull request	\N	0	1	20	t	2026-11-20 01:00:00+00
5eed00f0-0000-4000-8000-000000000077	5eed00e0-0000-4000-8000-000000000036	Làm tính năng	\N	1	1	50	t	2026-11-20 01:00:00+00
5eed00f0-0000-4000-8000-000000000078	5eed00e0-0000-4000-8000-000000000036	Viết báo cáo	\N	2	1	20	f	2026-11-20 01:00:00+00
5eed00f0-0000-4000-8000-000000000079	5eed00e0-0000-4000-8000-000000000037	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-21 12:00:00+00
5eed00f0-0000-4000-8000-00000000007a	5eed00e0-0000-4000-8000-000000000037	Listening section 3–4	\N	1	1	15	f	2026-11-21 12:00:00+00
5eed00f0-0000-4000-8000-00000000007b	5eed00e0-0000-4000-8000-000000000037	Speaking part 2	\N	2	1	15	t	2026-11-21 12:00:00+00
5eed00f0-0000-4000-8000-00000000007c	5eed00e0-0000-4000-8000-000000000038	Khởi động	\N	0	1	10	t	2026-11-21 09:30:00+00
5eed00f0-0000-4000-8000-00000000007d	5eed00e0-0000-4000-8000-000000000038	Bài chính	\N	1	1	40	f	2026-11-21 09:30:00+00
5eed00f0-0000-4000-8000-00000000007e	5eed00e0-0000-4000-8000-000000000038	Cardio	\N	2	1	10	t	2026-11-21 09:30:00+00
5eed00f0-0000-4000-8000-00000000007f	5eed00e0-0000-4000-8000-00000000003a	Khởi động	\N	0	1	5	t	2026-11-22 22:00:00+00
5eed00f0-0000-4000-8000-000000000080	5eed00e0-0000-4000-8000-00000000003a	Chạy 5 km	\N	1	1	30	t	2026-11-22 22:00:00+00
5eed00f0-0000-4000-8000-000000000081	5eed00e0-0000-4000-8000-00000000003a	Giãn cơ	\N	2	1	5	t	2026-11-22 22:00:00+00
5eed00f0-0000-4000-8000-000000000082	5eed00e0-0000-4000-8000-00000000003b	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-23 12:00:00+00
5eed00f0-0000-4000-8000-000000000083	5eed00e0-0000-4000-8000-00000000003b	Listening section 3–4	\N	1	1	15	f	2026-11-23 12:00:00+00
5eed00f0-0000-4000-8000-000000000084	5eed00e0-0000-4000-8000-00000000003b	Speaking part 2	\N	2	1	15	t	2026-11-23 12:00:00+00
5eed00f0-0000-4000-8000-000000000085	5eed00e0-0000-4000-8000-00000000003c	Review pull request	\N	0	1	20	t	2026-11-23 01:00:00+00
5eed00f0-0000-4000-8000-000000000086	5eed00e0-0000-4000-8000-00000000003c	Làm tính năng	\N	1	1	50	t	2026-11-23 01:00:00+00
5eed00f0-0000-4000-8000-000000000087	5eed00e0-0000-4000-8000-00000000003c	Viết báo cáo	\N	2	1	20	t	2026-11-23 01:00:00+00
5eed00f0-0000-4000-8000-000000000088	5eed00e0-0000-4000-8000-00000000003e	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-24 12:00:00+00
5eed00f0-0000-4000-8000-000000000089	5eed00e0-0000-4000-8000-00000000003e	Listening section 3–4	\N	1	1	15	t	2026-11-24 12:00:00+00
5eed00f0-0000-4000-8000-00000000008a	5eed00e0-0000-4000-8000-00000000003e	Speaking part 2	\N	2	1	15	t	2026-11-24 12:00:00+00
5eed00f0-0000-4000-8000-00000000008b	5eed00e0-0000-4000-8000-000000000040	Review pull request	\N	0	1	20	t	2026-11-24 01:00:00+00
5eed00f0-0000-4000-8000-00000000008c	5eed00e0-0000-4000-8000-000000000040	Làm tính năng	\N	1	1	50	t	2026-11-24 01:00:00+00
5eed00f0-0000-4000-8000-00000000008d	5eed00e0-0000-4000-8000-000000000040	Viết báo cáo	\N	2	1	20	t	2026-11-24 01:00:00+00
5eed00f0-0000-4000-8000-00000000008e	5eed00e0-0000-4000-8000-000000000042	Khởi động	\N	0	1	10	t	2026-11-24 09:30:00+00
5eed00f0-0000-4000-8000-00000000008f	5eed00e0-0000-4000-8000-000000000042	Bài chính	\N	1	1	40	t	2026-11-24 09:30:00+00
5eed00f0-0000-4000-8000-000000000090	5eed00e0-0000-4000-8000-000000000042	Cardio	\N	2	1	10	t	2026-11-24 09:30:00+00
5eed00f0-0000-4000-8000-000000000091	5eed00e0-0000-4000-8000-000000000043	Khởi động	\N	0	1	5	t	2026-11-24 22:00:00+00
5eed00f0-0000-4000-8000-000000000092	5eed00e0-0000-4000-8000-000000000043	Chạy 5 km	\N	1	1	30	t	2026-11-24 22:00:00+00
5eed00f0-0000-4000-8000-000000000093	5eed00e0-0000-4000-8000-000000000043	Giãn cơ	\N	2	1	5	t	2026-11-24 22:00:00+00
5eed00f0-0000-4000-8000-000000000094	5eed00e0-0000-4000-8000-000000000044	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-25 12:00:00+00
5eed00f0-0000-4000-8000-000000000095	5eed00e0-0000-4000-8000-000000000044	Listening section 3–4	\N	1	1	15	t	2026-11-25 12:00:00+00
5eed00f0-0000-4000-8000-000000000096	5eed00e0-0000-4000-8000-000000000044	Speaking part 2	\N	2	1	15	t	2026-11-25 12:00:00+00
5eed00f0-0000-4000-8000-000000000097	5eed00e0-0000-4000-8000-000000000047	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-26 12:00:00+00
5eed00f0-0000-4000-8000-000000000098	5eed00e0-0000-4000-8000-000000000047	Listening section 3–4	\N	1	1	15	t	2026-11-26 12:00:00+00
5eed00f0-0000-4000-8000-000000000099	5eed00e0-0000-4000-8000-000000000047	Speaking part 2	\N	2	1	15	t	2026-11-26 12:00:00+00
5eed00f0-0000-4000-8000-00000000009a	5eed00e0-0000-4000-8000-000000000048	Review pull request	\N	0	1	20	t	2026-11-26 01:00:00+00
5eed00f0-0000-4000-8000-00000000009b	5eed00e0-0000-4000-8000-000000000048	Làm tính năng	\N	1	1	50	t	2026-11-26 01:00:00+00
5eed00f0-0000-4000-8000-00000000009c	5eed00e0-0000-4000-8000-000000000048	Viết báo cáo	\N	2	1	20	t	2026-11-26 01:00:00+00
5eed00f0-0000-4000-8000-00000000009d	5eed00e0-0000-4000-8000-00000000004a	Khởi động	\N	0	1	10	t	2026-11-26 09:30:00+00
5eed00f0-0000-4000-8000-00000000009e	5eed00e0-0000-4000-8000-00000000004a	Bài chính	\N	1	1	40	t	2026-11-26 09:30:00+00
5eed00f0-0000-4000-8000-00000000009f	5eed00e0-0000-4000-8000-00000000004a	Cardio	\N	2	1	10	t	2026-11-26 09:30:00+00
5eed00f0-0000-4000-8000-0000000000a0	5eed00e0-0000-4000-8000-00000000004b	Khởi động	\N	0	1	5	t	2026-11-26 22:00:00+00
5eed00f0-0000-4000-8000-0000000000a1	5eed00e0-0000-4000-8000-00000000004b	Chạy 5 km	\N	1	1	30	t	2026-11-26 22:00:00+00
5eed00f0-0000-4000-8000-0000000000a2	5eed00e0-0000-4000-8000-00000000004b	Giãn cơ	\N	2	1	5	t	2026-11-26 22:00:00+00
5eed00f0-0000-4000-8000-0000000000a3	5eed00e0-0000-4000-8000-00000000004c	Review pull request	\N	0	1	20	t	2026-11-27 01:00:00+00
5eed00f0-0000-4000-8000-0000000000a4	5eed00e0-0000-4000-8000-00000000004c	Làm tính năng	\N	1	1	50	t	2026-11-27 01:00:00+00
5eed00f0-0000-4000-8000-0000000000a5	5eed00e0-0000-4000-8000-00000000004c	Viết báo cáo	\N	2	1	20	t	2026-11-27 01:00:00+00
5eed00f0-0000-4000-8000-0000000000a6	5eed00e0-0000-4000-8000-000000000050	Khởi động	\N	0	1	10	t	2026-11-28 09:30:00+00
5eed00f0-0000-4000-8000-0000000000a7	5eed00e0-0000-4000-8000-000000000050	Bài chính	\N	1	1	40	t	2026-11-28 09:30:00+00
5eed00f0-0000-4000-8000-0000000000a8	5eed00e0-0000-4000-8000-000000000050	Cardio	\N	2	1	10	t	2026-11-28 09:30:00+00
5eed00f0-0000-4000-8000-0000000000a9	5eed00e0-0000-4000-8000-000000000052	Khởi động	\N	0	1	5	t	2026-11-29 22:00:00+00
5eed00f0-0000-4000-8000-0000000000aa	5eed00e0-0000-4000-8000-000000000052	Chạy 5 km	\N	1	1	30	f	2026-11-29 22:00:00+00
5eed00f0-0000-4000-8000-0000000000ab	5eed00e0-0000-4000-8000-000000000052	Giãn cơ	\N	2	1	5	t	2026-11-29 22:00:00+00
5eed00f0-0000-4000-8000-0000000000ac	5eed00e0-0000-4000-8000-000000000053	Từ vựng Cambridge 16	\N	0	1	15	t	2026-11-30 12:00:00+00
5eed00f0-0000-4000-8000-0000000000ad	5eed00e0-0000-4000-8000-000000000053	Listening section 3–4	\N	1	1	15	t	2026-11-30 12:00:00+00
5eed00f0-0000-4000-8000-0000000000ae	5eed00e0-0000-4000-8000-000000000053	Speaking part 2	\N	2	1	15	f	2026-11-30 12:00:00+00
5eed00f0-0000-4000-8000-0000000000af	5eed00e0-0000-4000-8000-000000000055	Review pull request	\N	0	1	20	t	2026-11-30 01:00:00+00
5eed00f0-0000-4000-8000-0000000000b0	5eed00e0-0000-4000-8000-000000000055	Làm tính năng	\N	1	1	50	t	2026-11-30 01:00:00+00
5eed00f0-0000-4000-8000-0000000000b1	5eed00e0-0000-4000-8000-000000000055	Viết báo cáo	\N	2	1	20	t	2026-11-30 01:00:00+00
5eed00f0-0000-4000-8000-0000000000b2	5eed00e0-0000-4000-8000-000000000057	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-01 12:00:00+00
5eed00f0-0000-4000-8000-0000000000b3	5eed00e0-0000-4000-8000-000000000057	Listening section 3–4	\N	1	1	15	t	2026-12-01 12:00:00+00
5eed00f0-0000-4000-8000-0000000000b4	5eed00e0-0000-4000-8000-000000000057	Speaking part 2	\N	2	1	15	t	2026-12-01 12:00:00+00
5eed00f0-0000-4000-8000-0000000000b5	5eed00e0-0000-4000-8000-000000000059	Khởi động	\N	0	1	10	t	2026-12-01 09:30:00+00
5eed00f0-0000-4000-8000-0000000000b6	5eed00e0-0000-4000-8000-000000000059	Bài chính	\N	1	1	40	t	2026-12-01 09:30:00+00
5eed00f0-0000-4000-8000-0000000000b7	5eed00e0-0000-4000-8000-000000000059	Cardio	\N	2	1	10	t	2026-12-01 09:30:00+00
5eed00f0-0000-4000-8000-0000000000b8	5eed00e0-0000-4000-8000-00000000005a	Khởi động	\N	0	1	5	t	2026-12-01 22:00:00+00
5eed00f0-0000-4000-8000-0000000000b9	5eed00e0-0000-4000-8000-00000000005a	Chạy 5 km	\N	1	1	30	f	2026-12-01 22:00:00+00
5eed00f0-0000-4000-8000-0000000000ba	5eed00e0-0000-4000-8000-00000000005a	Giãn cơ	\N	2	1	5	t	2026-12-01 22:00:00+00
5eed00f0-0000-4000-8000-0000000000bb	5eed00e0-0000-4000-8000-00000000005b	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-02 12:00:00+00
5eed00f0-0000-4000-8000-0000000000bc	5eed00e0-0000-4000-8000-00000000005b	Listening section 3–4	\N	1	1	15	t	2026-12-02 12:00:00+00
5eed00f0-0000-4000-8000-0000000000bd	5eed00e0-0000-4000-8000-00000000005b	Speaking part 2	\N	2	1	15	f	2026-12-02 12:00:00+00
5eed00f0-0000-4000-8000-0000000000be	5eed00e0-0000-4000-8000-00000000005e	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-03 12:00:00+00
5eed00f0-0000-4000-8000-0000000000bf	5eed00e0-0000-4000-8000-00000000005e	Listening section 3–4	\N	1	1	15	f	2026-12-03 12:00:00+00
5eed00f0-0000-4000-8000-0000000000c0	5eed00e0-0000-4000-8000-00000000005e	Speaking part 2	\N	2	1	15	t	2026-12-03 12:00:00+00
5eed00f0-0000-4000-8000-0000000000c1	5eed00e0-0000-4000-8000-000000000061	Khởi động	\N	0	1	10	t	2026-12-03 09:30:00+00
5eed00f0-0000-4000-8000-0000000000c2	5eed00e0-0000-4000-8000-000000000061	Bài chính	\N	1	1	40	t	2026-12-03 09:30:00+00
5eed00f0-0000-4000-8000-0000000000c3	5eed00e0-0000-4000-8000-000000000061	Cardio	\N	2	1	10	t	2026-12-03 09:30:00+00
5eed00f0-0000-4000-8000-0000000000c4	5eed00e0-0000-4000-8000-000000000062	Khởi động	\N	0	1	5	t	2026-12-03 22:00:00+00
5eed00f0-0000-4000-8000-0000000000c5	5eed00e0-0000-4000-8000-000000000062	Chạy 5 km	\N	1	1	30	t	2026-12-03 22:00:00+00
5eed00f0-0000-4000-8000-0000000000c6	5eed00e0-0000-4000-8000-000000000062	Giãn cơ	\N	2	1	5	t	2026-12-03 22:00:00+00
5eed00f0-0000-4000-8000-0000000000c7	5eed00e0-0000-4000-8000-000000000063	Review pull request	\N	0	1	20	t	2026-12-04 01:00:00+00
5eed00f0-0000-4000-8000-0000000000c8	5eed00e0-0000-4000-8000-000000000063	Làm tính năng	\N	1	1	50	t	2026-12-04 01:00:00+00
5eed00f0-0000-4000-8000-0000000000c9	5eed00e0-0000-4000-8000-000000000063	Viết báo cáo	\N	2	1	20	f	2026-12-04 01:00:00+00
5eed00f0-0000-4000-8000-0000000000ca	5eed00e0-0000-4000-8000-000000000065	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-05 12:00:00+00
5eed00f0-0000-4000-8000-0000000000cb	5eed00e0-0000-4000-8000-000000000065	Listening section 3–4	\N	1	1	15	t	2026-12-05 12:00:00+00
5eed00f0-0000-4000-8000-0000000000cc	5eed00e0-0000-4000-8000-000000000065	Speaking part 2	\N	2	1	15	t	2026-12-05 12:00:00+00
5eed00f0-0000-4000-8000-0000000000cd	5eed00e0-0000-4000-8000-000000000068	Khởi động	\N	0	1	10	t	2026-12-05 09:30:00+00
5eed00f0-0000-4000-8000-0000000000ce	5eed00e0-0000-4000-8000-000000000068	Bài chính	\N	1	1	40	t	2026-12-05 09:30:00+00
5eed00f0-0000-4000-8000-0000000000cf	5eed00e0-0000-4000-8000-000000000068	Cardio	\N	2	1	10	f	2026-12-05 09:30:00+00
5eed00f0-0000-4000-8000-0000000000d0	5eed00e0-0000-4000-8000-00000000006b	Khởi động	\N	0	1	5	t	2026-12-06 22:00:00+00
5eed00f0-0000-4000-8000-0000000000d1	5eed00e0-0000-4000-8000-00000000006b	Chạy 5 km	\N	1	1	30	f	2026-12-06 22:00:00+00
5eed00f0-0000-4000-8000-0000000000d2	5eed00e0-0000-4000-8000-00000000006b	Giãn cơ	\N	2	1	5	t	2026-12-06 22:00:00+00
5eed00f0-0000-4000-8000-0000000000d3	5eed00e0-0000-4000-8000-00000000006c	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-07 12:00:00+00
5eed00f0-0000-4000-8000-0000000000d4	5eed00e0-0000-4000-8000-00000000006c	Listening section 3–4	\N	1	1	15	t	2026-12-07 12:00:00+00
5eed00f0-0000-4000-8000-0000000000d5	5eed00e0-0000-4000-8000-00000000006c	Speaking part 2	\N	2	1	15	t	2026-12-07 12:00:00+00
5eed00f0-0000-4000-8000-0000000000d6	5eed00e0-0000-4000-8000-00000000006e	Review pull request	\N	0	1	20	t	2026-12-07 01:00:00+00
5eed00f0-0000-4000-8000-0000000000d7	5eed00e0-0000-4000-8000-00000000006e	Làm tính năng	\N	1	1	50	f	2026-12-07 01:00:00+00
5eed00f0-0000-4000-8000-0000000000d8	5eed00e0-0000-4000-8000-00000000006e	Viết báo cáo	\N	2	1	20	t	2026-12-07 01:00:00+00
5eed00f0-0000-4000-8000-0000000000d9	5eed00e0-0000-4000-8000-000000000070	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-08 12:00:00+00
5eed00f0-0000-4000-8000-0000000000da	5eed00e0-0000-4000-8000-000000000070	Listening section 3–4	\N	1	1	15	t	2026-12-08 12:00:00+00
5eed00f0-0000-4000-8000-0000000000db	5eed00e0-0000-4000-8000-000000000070	Speaking part 2	\N	2	1	15	t	2026-12-08 12:00:00+00
5eed00f0-0000-4000-8000-0000000000dc	5eed00e0-0000-4000-8000-000000000073	Khởi động	\N	0	1	5	t	2026-12-08 22:00:00+00
5eed00f0-0000-4000-8000-0000000000dd	5eed00e0-0000-4000-8000-000000000073	Chạy 5 km	\N	1	1	30	f	2026-12-08 22:00:00+00
5eed00f0-0000-4000-8000-0000000000de	5eed00e0-0000-4000-8000-000000000073	Giãn cơ	\N	2	1	5	t	2026-12-08 22:00:00+00
5eed00f0-0000-4000-8000-0000000000df	5eed00e0-0000-4000-8000-000000000074	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-09 12:00:00+00
5eed00f0-0000-4000-8000-0000000000e0	5eed00e0-0000-4000-8000-000000000074	Listening section 3–4	\N	1	1	15	t	2026-12-09 12:00:00+00
5eed00f0-0000-4000-8000-0000000000e1	5eed00e0-0000-4000-8000-000000000074	Speaking part 2	\N	2	1	15	t	2026-12-09 12:00:00+00
5eed00f0-0000-4000-8000-0000000000e2	5eed00e0-0000-4000-8000-000000000076	Review pull request	\N	0	1	20	t	2026-12-09 01:00:00+00
5eed00f0-0000-4000-8000-0000000000e3	5eed00e0-0000-4000-8000-000000000076	Làm tính năng	\N	1	1	50	t	2026-12-09 01:00:00+00
5eed00f0-0000-4000-8000-0000000000e4	5eed00e0-0000-4000-8000-000000000076	Viết báo cáo	\N	2	1	20	t	2026-12-09 01:00:00+00
5eed00f0-0000-4000-8000-0000000000e5	5eed00e0-0000-4000-8000-000000000078	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-10 12:00:00+00
5eed00f0-0000-4000-8000-0000000000e6	5eed00e0-0000-4000-8000-000000000078	Listening section 3–4	\N	1	1	15	t	2026-12-10 12:00:00+00
5eed00f0-0000-4000-8000-0000000000e7	5eed00e0-0000-4000-8000-000000000078	Speaking part 2	\N	2	1	15	t	2026-12-10 12:00:00+00
5eed00f0-0000-4000-8000-0000000000e8	5eed00e0-0000-4000-8000-00000000007a	Review pull request	\N	0	1	20	t	2026-12-10 01:00:00+00
5eed00f0-0000-4000-8000-0000000000e9	5eed00e0-0000-4000-8000-00000000007a	Làm tính năng	\N	1	1	50	t	2026-12-10 01:00:00+00
5eed00f0-0000-4000-8000-0000000000ea	5eed00e0-0000-4000-8000-00000000007a	Viết báo cáo	\N	2	1	20	t	2026-12-10 01:00:00+00
5eed00f0-0000-4000-8000-0000000000eb	5eed00e0-0000-4000-8000-00000000007c	Khởi động	\N	0	1	10	t	2026-12-10 09:30:00+00
5eed00f0-0000-4000-8000-0000000000ec	5eed00e0-0000-4000-8000-00000000007c	Bài chính	\N	1	1	40	t	2026-12-10 09:30:00+00
5eed00f0-0000-4000-8000-0000000000ed	5eed00e0-0000-4000-8000-00000000007c	Cardio	\N	2	1	10	t	2026-12-10 09:30:00+00
5eed00f0-0000-4000-8000-0000000000ee	5eed00e0-0000-4000-8000-00000000007d	Khởi động	\N	0	1	5	t	2026-12-10 22:00:00+00
5eed00f0-0000-4000-8000-0000000000ef	5eed00e0-0000-4000-8000-00000000007d	Chạy 5 km	\N	1	1	30	t	2026-12-10 22:00:00+00
5eed00f0-0000-4000-8000-0000000000f0	5eed00e0-0000-4000-8000-00000000007d	Giãn cơ	\N	2	1	5	t	2026-12-10 22:00:00+00
5eed00f0-0000-4000-8000-0000000000f1	5eed00e0-0000-4000-8000-00000000007e	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-11 12:00:00+00
5eed00f0-0000-4000-8000-0000000000f2	5eed00e0-0000-4000-8000-00000000007e	Listening section 3–4	\N	1	1	15	f	2026-12-11 12:00:00+00
5eed00f0-0000-4000-8000-0000000000f3	5eed00e0-0000-4000-8000-00000000007e	Speaking part 2	\N	2	1	15	f	2026-12-11 12:00:00+00
5eed00f0-0000-4000-8000-0000000000f4	5eed00e0-0000-4000-8000-000000000081	Từ vựng Cambridge 16	\N	0	1	15	f	2026-12-12 12:00:00+00
5eed00f0-0000-4000-8000-0000000000f5	5eed00e0-0000-4000-8000-000000000081	Listening section 3–4	\N	1	1	15	t	2026-12-12 12:00:00+00
5eed00f0-0000-4000-8000-0000000000f6	5eed00e0-0000-4000-8000-000000000081	Speaking part 2	\N	2	1	15	t	2026-12-12 12:00:00+00
5eed00f0-0000-4000-8000-0000000000f7	5eed00e0-0000-4000-8000-000000000084	Khởi động	\N	0	1	10	t	2026-12-12 09:30:00+00
5eed00f0-0000-4000-8000-0000000000f8	5eed00e0-0000-4000-8000-000000000084	Bài chính	\N	1	1	40	t	2026-12-12 09:30:00+00
5eed00f0-0000-4000-8000-0000000000f9	5eed00e0-0000-4000-8000-000000000084	Cardio	\N	2	1	10	t	2026-12-12 09:30:00+00
5eed00f0-0000-4000-8000-0000000000fa	5eed00e0-0000-4000-8000-000000000087	Khởi động	\N	0	1	5	t	2026-12-13 22:00:00+00
5eed00f0-0000-4000-8000-0000000000fb	5eed00e0-0000-4000-8000-000000000087	Chạy 5 km	\N	1	1	30	t	2026-12-13 22:00:00+00
5eed00f0-0000-4000-8000-0000000000fc	5eed00e0-0000-4000-8000-000000000087	Giãn cơ	\N	2	1	5	t	2026-12-13 22:00:00+00
5eed00f0-0000-4000-8000-0000000000fd	5eed00e0-0000-4000-8000-000000000088	Từ vựng Cambridge 16	\N	0	1	15	t	2026-12-14 12:00:00+00
5eed00f0-0000-4000-8000-0000000000fe	5eed00e0-0000-4000-8000-000000000088	Listening section 3–4	\N	1	1	15	t	2026-12-14 12:00:00+00
5eed00f0-0000-4000-8000-0000000000ff	5eed00e0-0000-4000-8000-000000000088	Speaking part 2	\N	2	1	15	t	2026-12-14 12:00:00+00
5eed00f0-0000-4000-8000-000000000100	5eed00e0-0000-4000-8000-000000000089	Review pull request	\N	0	1	20	t	2026-12-14 01:00:00+00
5eed00f0-0000-4000-8000-000000000101	5eed00e0-0000-4000-8000-000000000089	Làm tính năng	\N	1	1	50	t	2026-12-14 01:00:00+00
5eed00f0-0000-4000-8000-000000000102	5eed00e0-0000-4000-8000-000000000089	Viết báo cáo	\N	2	1	20	t	2026-12-14 01:00:00+00
5eed00f0-0000-4000-8000-000000000103	5eed00e0-0000-4000-8000-00000000008b	Chuẩn bị slide tiến độ	\N	0	1	\N	t	2026-11-24 13:30:00+00
5eed00f0-0000-4000-8000-000000000104	5eed00e0-0000-4000-8000-00000000008b	Chốt phân công tuần sau	\N	1	1	\N	t	2026-11-24 13:30:00+00
5eed00f0-0000-4000-8000-000000000105	5eed00e0-0000-4000-8000-00000000008e	Listening	\N	0	1	\N	t	2026-12-04 13:30:00+00
5eed00f0-0000-4000-8000-000000000106	5eed00e0-0000-4000-8000-00000000008e	Reading	\N	1	1	\N	t	2026-12-04 13:30:00+00
5eed00f0-0000-4000-8000-000000000107	5eed00e0-0000-4000-8000-00000000008e	Writing task 1 + 2	\N	2	1	\N	t	2026-12-04 13:30:00+00
5eed00f0-0000-4000-8000-000000000108	5eed00e0-0000-4000-8000-00000000008f	Demo tính năng lịch	\N	0	1	\N	t	2026-12-03 13:30:00+00
5eed00f0-0000-4000-8000-000000000109	5eed00e0-0000-4000-8000-00000000008f	Nhận góp ý của thầy	\N	1	1	\N	t	2026-12-03 13:30:00+00
5eed00f0-0000-4000-8000-00000000010a	5eed00e0-0000-4000-8000-000000000090	Ghép phần của các bạn	\N	0	1	\N	f	2026-12-08 13:30:00+00
5eed00f0-0000-4000-8000-00000000010b	5eed00e0-0000-4000-8000-000000000090	Nộp lên LMS	\N	1	1	\N	f	2026-12-08 13:30:00+00
5eed00f0-0000-4000-8000-00000000010c	5eed00e0-0000-4000-8000-000000000092	Cập nhật tiến độ trợ lý AI	\N	0	1	\N	f	2026-12-14 13:30:00+00
5eed00f0-0000-4000-8000-00000000010d	5eed00e0-0000-4000-8000-000000000093	Viết phần kết quả	\N	0	1	\N	f	2026-12-15 13:30:00+00
5eed00f0-0000-4000-8000-00000000010e	5eed00e0-0000-4000-8000-000000000093	Chỉnh format theo mẫu	\N	1	1	\N	f	2026-12-15 13:30:00+00
5eed00f0-0000-4000-8000-00000000010f	5eed00e0-0000-4000-8000-000000000093	Nộp lên LMS	\N	2	1	\N	f	2026-12-15 13:30:00+00
5eed00f0-0000-4000-8000-000000000110	5eed00e0-0000-4000-8000-000000000095	Listening	\N	0	1	\N	f	2026-12-16 13:30:00+00
5eed00f0-0000-4000-8000-000000000111	5eed00e0-0000-4000-8000-000000000095	Reading	\N	1	1	\N	f	2026-12-16 13:30:00+00
5eed00f0-0000-4000-8000-000000000112	5eed00e0-0000-4000-8000-000000000095	Writing task 1 + 2	\N	2	1	\N	f	2026-12-16 13:30:00+00
5eed00f0-0000-4000-8000-000000000113	5eed00e0-0000-4000-8000-000000000096	Đặt bánh	\N	0	1	\N	f	2026-12-17 13:30:00+00
5eed00f0-0000-4000-8000-000000000114	5eed00e0-0000-4000-8000-000000000096	Mua hoa	\N	1	1	\N	f	2026-12-17 13:30:00+00
\.


--
-- Data for Name: Events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Events" ("Id", "Title", "StartTime", "EndTime", "HabitId", "IsCompleted", "CreatedAt", "ActualDuration", "TargetDuration", "UserId", "CategoryId", "GoogleEventId", "ExceptionDate", "ParentEventId", "RecurrenceExceptionDates", "RecurrenceRule", "AwardedXp", "ReminderMinutesBefore") FROM stdin;
5eed00e0-0000-4000-8000-000000000001	Chạy bộ buổi sáng	2026-11-01 23:00:00+00	2026-11-01 23:40:00+00	5eed00a0-0000-4000-8000-000000000001	f	2026-11-01 15:15:00+00	\N	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	\N	\N	\N	RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR	0	{15}
5eed00e0-0000-4000-8000-000000000002	Học IELTS	2026-11-02 13:00:00+00	2026-11-02 13:45:00+00	5eed00a0-0000-4000-8000-000000000002	f	2026-11-01 15:15:00+00	\N	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	\N	\N	2026-12-05T13:00:00Z	RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR,SA	0	{15}
5eed00e0-0000-4000-8000-000000000003	Đọc sách	2026-11-02 14:30:00+00	2026-11-02 14:50:00+00	5eed00a0-0000-4000-8000-000000000003	f	2026-11-01 15:15:00+00	\N	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	\N	\N	\N	RRULE:FREQ=DAILY	0	{5}
5eed00e0-0000-4000-8000-000000000004	Deep work: Đồ án tốt nghiệp	2026-11-02 02:00:00+00	2026-11-02 03:30:00+00	5eed00a0-0000-4000-8000-000000000004	f	2026-11-01 15:15:00+00	\N	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	\N	\N	2026-12-10T02:00:00Z	RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR	0	{15}
5eed00e0-0000-4000-8000-000000000005	Thiền 10 phút	2026-11-22 23:50:00+00	2026-11-23 00:00:00+00	5eed00a0-0000-4000-8000-000000000005	f	2026-11-22 15:15:00+00	\N	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	\N	\N	\N	RRULE:FREQ=DAILY	0	{0}
5eed00e0-0000-4000-8000-000000000006	Gym	2026-11-17 10:30:00+00	2026-11-17 11:30:00+00	5eed00a0-0000-4000-8000-000000000006	f	2026-11-16 15:15:00+00	\N	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	\N	\N	\N	RRULE:FREQ=WEEKLY;BYDAY=TU,TH,SA	0	{30}
5eed00e0-0000-4000-8000-00000000008b	Họp nhóm đồ án	2026-11-28 07:00:00+00	2026-11-28 08:00:00+00		t	2026-11-24 13:30:00+00	\N	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	\N	\N	\N	\N	34	{}
5eed00e0-0000-4000-8000-00000000008c	Khám răng định kỳ	2026-11-29 02:00:00+00	2026-11-29 03:00:00+00		t	2026-11-24 13:30:00+00	\N	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000005	\N	\N	\N	\N	\N	36	{}
5eed00e0-0000-4000-8000-00000000008d	Cà phê với Minh	2026-11-30 09:00:00+00	2026-11-30 10:30:00+00		t	2026-11-25 13:30:00+00	\N	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000005	\N	\N	\N	\N	\N	38	{}
5eed00e0-0000-4000-8000-00000000008e	Mock test IELTS (full)	2026-12-06 01:00:00+00	2026-12-06 04:00:00+00		t	2026-12-04 13:30:00+00	02:50:00	03:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	\N	\N	\N	\N	50	{}
5eed00e0-0000-4000-8000-00000000008f	Họp nhóm đồ án	2026-12-09 07:00:00+00	2026-12-09 08:00:00+00		t	2026-12-03 13:30:00+00	00:55:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	\N	\N	\N	\N	56	{}
5eed00e0-0000-4000-8000-000000000090	Nộp bài tập nhóm môn Kiến trúc phần mềm	2026-12-11 16:00:00+00	2026-12-11 16:30:00+00		f	2026-12-08 13:30:00+00	\N	00:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	\N	\N	\N	\N	0	{}
5eed00e0-0000-4000-8000-000000000091	Dọn phòng + giặt đồ	2026-12-13 03:00:00+00	2026-12-13 04:00:00+00		t	2026-12-10 13:30:00+00	00:50:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000005	\N	\N	\N	\N	\N	64	{}
5eed00e0-0000-4000-8000-000000000092	Họp nhóm đồ án	2026-12-16 07:00:00+00	2026-12-16 08:00:00+00		f	2026-12-14 13:30:00+00	\N	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	\N	\N	\N	\N	0	{30}
5eed00e0-0000-4000-8000-000000000093	Deadline nộp báo cáo giữa kỳ	2026-12-18 10:00:00+00	2026-12-18 11:00:00+00		f	2026-12-15 13:30:00+00	\N	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	\N	\N	\N	\N	0	{30}
5eed00e0-0000-4000-8000-000000000094	Cà phê với Minh	2026-12-19 09:00:00+00	2026-12-19 10:30:00+00		f	2026-12-16 13:30:00+00	\N	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000005	\N	\N	\N	\N	\N	0	{30}
5eed00e0-0000-4000-8000-000000000095	Mock test IELTS (full)	2026-12-20 01:00:00+00	2026-12-20 04:00:00+00		f	2026-12-16 13:30:00+00	\N	03:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	\N	\N	\N	\N	0	{30}
5eed00e0-0000-4000-8000-000000000096	Sinh nhật mẹ 🎂	2026-12-23 12:00:00+00	2026-12-23 14:00:00+00		f	2026-12-17 13:30:00+00	\N	02:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000005	\N	\N	\N	\N	\N	0	{30}
5eed00e0-0000-4000-8000-000000000097	Thi IELTS chính thức	2027-01-09 01:00:00+00	2027-01-09 05:00:00+00		f	2027-01-05 13:30:00+00	\N	04:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	\N	\N	\N	\N	0	{30}
5eed00e0-0000-4000-8000-000000000007	Chạy bộ buổi sáng	2026-11-01 23:00:00+00	2026-11-01 23:44:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-01 22:00:00+00	00:44:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-01 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000008	Học IELTS	2026-11-02 13:00:00+00	2026-11-02 13:45:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-02 12:00:00+00	00:45:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-02 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000009	Đọc sách	2026-11-02 14:30:00+00	2026-11-02 14:52:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-02 13:30:00+00	00:22:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-02 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	10	{5}
5eed00e0-0000-4000-8000-00000000000a	Deep work: Đồ án tốt nghiệp	2026-11-02 02:00:00+00	2026-11-02 03:26:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-02 01:00:00+00	01:26:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-02 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	10	{15}
5eed00e0-0000-4000-8000-00000000000b	Học IELTS	2026-11-03 13:00:00+00	2026-11-03 13:35:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-03 12:00:00+00	00:35:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-03 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	12	{15}
5eed00e0-0000-4000-8000-00000000000c	Chạy bộ buổi sáng	2026-11-03 23:00:00+00	2026-11-03 23:37:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-03 22:00:00+00	00:37:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-03 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000000d	Học IELTS	2026-11-04 13:00:00+00	2026-11-04 13:39:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-04 12:00:00+00	00:39:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-04 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000000e	Deep work: Đồ án tốt nghiệp	2026-11-04 02:00:00+00	2026-11-04 03:25:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-04 01:00:00+00	01:25:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-04 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000000f	Học IELTS	2026-11-05 13:00:00+00	2026-11-05 13:50:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-05 12:00:00+00	00:50:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-05 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	16	{15}
5eed00e0-0000-4000-8000-000000000010	Đọc sách	2026-11-05 14:30:00+00	2026-11-05 14:46:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-05 13:30:00+00	00:16:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-05 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	16	{5}
5eed00e0-0000-4000-8000-000000000011	Học IELTS	2026-11-06 13:00:00+00	2026-11-06 13:45:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-06 12:00:00+00	00:45:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-06 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	18	{15}
5eed00e0-0000-4000-8000-000000000012	Đọc sách	2026-11-06 14:30:00+00	2026-11-06 14:48:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-06 13:30:00+00	00:18:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-06 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	18	{5}
5eed00e0-0000-4000-8000-000000000013	Deep work: Đồ án tốt nghiệp	2026-11-06 02:00:00+00	2026-11-06 03:29:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-06 01:00:00+00	01:29:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-06 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	18	{15}
5eed00e0-0000-4000-8000-000000000014	Đọc sách	2026-11-07 14:30:00+00	2026-11-07 14:54:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-07 13:30:00+00	00:24:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-07 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	20	{5}
5eed00e0-0000-4000-8000-000000000015	Chạy bộ buổi sáng	2026-11-08 23:00:00+00	2026-11-08 23:38:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-08 22:00:00+00	00:38:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-08 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000016	Học IELTS	2026-11-09 13:00:00+00	2026-11-09 13:50:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-09 12:00:00+00	00:50:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-09 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000017	Đọc sách	2026-11-09 14:30:00+00	2026-11-09 14:58:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-09 13:30:00+00	00:28:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-09 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	10	{5}
5eed00e0-0000-4000-8000-000000000018	Deep work: Đồ án tốt nghiệp	2026-11-09 02:00:00+00	2026-11-09 03:24:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-09 01:00:00+00	01:24:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-09 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000019	Học IELTS	2026-11-10 13:00:00+00	2026-11-10 13:45:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-10 12:00:00+00	00:45:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-10 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	12	{15}
5eed00e0-0000-4000-8000-00000000001a	Đọc sách	2026-11-10 14:30:00+00	2026-11-10 15:02:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-10 13:30:00+00	00:32:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-10 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	12	{5}
5eed00e0-0000-4000-8000-00000000001b	Deep work: Đồ án tốt nghiệp	2026-11-10 02:00:00+00	2026-11-10 02:57:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-10 01:00:00+00	00:57:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-10 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	12	{15}
5eed00e0-0000-4000-8000-00000000001c	Chạy bộ buổi sáng	2026-11-10 23:00:00+00	2026-11-10 23:43:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-10 22:00:00+00	00:43:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-10 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000001d	Học IELTS	2026-11-11 13:00:00+00	2026-11-11 13:49:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-11 12:00:00+00	00:49:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-11 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000001e	Đọc sách	2026-11-11 14:30:00+00	2026-11-11 14:58:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-11 13:30:00+00	00:28:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-11 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	14	{5}
5eed00e0-0000-4000-8000-00000000001f	Deep work: Đồ án tốt nghiệp	2026-11-11 02:00:00+00	2026-11-11 03:24:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-11 01:00:00+00	01:24:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-11 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	14	{15}
5eed00e0-0000-4000-8000-000000000020	Học IELTS	2026-11-12 13:00:00+00	2026-11-12 13:32:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-12 12:00:00+00	00:32:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-12 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	16	{15}
5eed00e0-0000-4000-8000-000000000021	Đọc sách	2026-11-12 14:30:00+00	2026-11-12 14:59:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-12 13:30:00+00	00:29:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-12 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	16	{5}
5eed00e0-0000-4000-8000-000000000022	Đọc sách	2026-11-13 14:30:00+00	2026-11-13 14:59:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-13 13:30:00+00	00:29:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-13 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	18	{5}
5eed00e0-0000-4000-8000-000000000023	Deep work: Đồ án tốt nghiệp	2026-11-13 02:00:00+00	2026-11-13 03:03:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-13 01:00:00+00	01:03:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-13 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	18	{15}
5eed00e0-0000-4000-8000-000000000024	Học IELTS	2026-11-14 13:00:00+00	2026-11-14 13:33:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-14 12:00:00+00	00:33:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-14 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	20	{15}
5eed00e0-0000-4000-8000-000000000025	Chạy bộ buổi sáng	2026-11-15 23:00:00+00	2026-11-15 23:42:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-15 22:00:00+00	00:42:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-15 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000026	Học IELTS	2026-11-16 13:00:00+00	2026-11-16 13:38:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-16 12:00:00+00	00:38:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-16 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000027	Đọc sách	2026-11-16 14:30:00+00	2026-11-16 15:01:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-16 13:30:00+00	00:31:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-16 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	10	{5}
5eed00e0-0000-4000-8000-000000000028	Deep work: Đồ án tốt nghiệp	2026-11-16 02:00:00+00	2026-11-16 03:03:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-16 01:00:00+00	01:03:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-16 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	10	{15}
5eed00e0-0000-4000-8000-000000000029	Học IELTS	2026-11-17 13:00:00+00	2026-11-17 13:37:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-17 12:00:00+00	00:37:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-17 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	12	{15}
5eed00e0-0000-4000-8000-00000000002a	Deep work: Đồ án tốt nghiệp	2026-11-17 02:00:00+00	2026-11-17 03:18:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-17 01:00:00+00	01:18:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-17 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	12	{15}
5eed00e0-0000-4000-8000-00000000002b	Gym	2026-11-17 10:30:00+00	2026-11-17 11:47:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-11-17 09:30:00+00	01:17:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-17 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	12	{30}
5eed00e0-0000-4000-8000-00000000002c	Chạy bộ buổi sáng	2026-11-17 23:00:00+00	2026-11-17 23:37:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-17 22:00:00+00	00:37:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-17 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000002d	Học IELTS	2026-11-18 13:00:00+00	2026-11-18 13:45:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-18 12:00:00+00	00:45:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-18 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	14	{15}
5eed00e0-0000-4000-8000-00000000002e	Đọc sách	2026-11-18 14:30:00+00	2026-11-18 14:46:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-18 13:30:00+00	00:16:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-18 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	14	{5}
5eed00e0-0000-4000-8000-00000000002f	Deep work: Đồ án tốt nghiệp	2026-11-18 02:00:00+00	2026-11-18 03:27:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-18 01:00:00+00	01:27:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-18 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	14	{15}
5eed00e0-0000-4000-8000-000000000030	Học IELTS	2026-11-19 13:00:00+00	2026-11-19 13:34:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-19 12:00:00+00	00:34:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-19 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	16	{15}
5eed00e0-0000-4000-8000-000000000031	Đọc sách	2026-11-19 14:30:00+00	2026-11-19 14:53:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-19 13:30:00+00	00:23:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-19 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	16	{5}
5eed00e0-0000-4000-8000-000000000032	Deep work: Đồ án tốt nghiệp	2026-11-19 02:00:00+00	2026-11-19 03:03:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-19 01:00:00+00	01:03:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-19 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	16	{15}
5eed00e0-0000-4000-8000-000000000033	Gym	2026-11-19 10:30:00+00	2026-11-19 11:19:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-11-19 09:30:00+00	00:49:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-19 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	16	{30}
5eed00e0-0000-4000-8000-000000000034	Chạy bộ buổi sáng	2026-11-19 23:00:00+00	2026-11-19 23:42:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-19 22:00:00+00	00:42:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-19 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	18	{15}
5eed00e0-0000-4000-8000-000000000035	Học IELTS	2026-11-20 13:00:00+00	2026-11-20 13:40:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-20 12:00:00+00	00:40:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-20 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	18	{15}
5eed00e0-0000-4000-8000-000000000036	Deep work: Đồ án tốt nghiệp	2026-11-20 02:00:00+00	2026-11-20 03:30:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-20 01:00:00+00	01:30:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-20 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	18	{15}
5eed00e0-0000-4000-8000-000000000037	Học IELTS	2026-11-21 13:00:00+00	2026-11-21 13:35:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-21 12:00:00+00	00:35:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-21 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	20	{15}
5eed00e0-0000-4000-8000-000000000038	Gym	2026-11-21 10:30:00+00	2026-11-21 11:21:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-11-21 09:30:00+00	00:51:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-21 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	20	{30}
5eed00e0-0000-4000-8000-000000000039	Đọc sách	2026-11-22 14:30:00+00	2026-11-22 14:45:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-22 13:30:00+00	00:15:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-22 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	22	{5}
5eed00e0-0000-4000-8000-00000000003a	Chạy bộ buổi sáng	2026-11-22 23:00:00+00	2026-11-22 23:35:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-22 22:00:00+00	00:35:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-22 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	24	{15}
5eed00e0-0000-4000-8000-00000000003b	Học IELTS	2026-11-23 13:00:00+00	2026-11-23 13:39:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-23 12:00:00+00	00:39:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-23 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	24	{15}
5eed00e0-0000-4000-8000-00000000003c	Deep work: Đồ án tốt nghiệp	2026-11-23 02:00:00+00	2026-11-23 03:10:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-23 01:00:00+00	01:10:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-23 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	24	{15}
5eed00e0-0000-4000-8000-00000000003d	Thiền 10 phút	2026-11-22 23:50:00+00	2026-11-23 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-22 22:50:00+00	00:08:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-22 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	24	{0}
5eed00e0-0000-4000-8000-00000000003e	Học IELTS	2026-11-24 13:00:00+00	2026-11-24 13:50:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-24 12:00:00+00	00:50:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-24 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	26	{15}
5eed00e0-0000-4000-8000-00000000003f	Đọc sách	2026-11-24 14:30:00+00	2026-11-24 14:49:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-24 13:30:00+00	00:19:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-24 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	26	{5}
5eed00e0-0000-4000-8000-000000000040	Deep work: Đồ án tốt nghiệp	2026-11-24 02:00:00+00	2026-11-24 03:17:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-24 01:00:00+00	01:17:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-24 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	26	{15}
5eed00e0-0000-4000-8000-000000000041	Thiền 10 phút	2026-11-23 23:50:00+00	2026-11-24 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-23 22:50:00+00	00:13:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-23 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	26	{0}
5eed00e0-0000-4000-8000-000000000042	Gym	2026-11-24 10:30:00+00	2026-11-24 11:24:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-11-24 09:30:00+00	00:54:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-24 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	26	{30}
5eed00e0-0000-4000-8000-000000000043	Chạy bộ buổi sáng	2026-11-24 23:00:00+00	2026-11-24 23:42:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-24 22:00:00+00	00:42:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-24 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	28	{15}
5eed00e0-0000-4000-8000-000000000044	Học IELTS	2026-11-25 13:00:00+00	2026-11-25 13:50:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-25 12:00:00+00	00:50:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-25 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	28	{15}
5eed00e0-0000-4000-8000-000000000045	Đọc sách	2026-11-25 14:30:00+00	2026-11-25 14:54:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-25 13:30:00+00	00:24:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-25 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	28	{5}
5eed00e0-0000-4000-8000-000000000046	Thiền 10 phút	2026-11-24 23:50:00+00	2026-11-25 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-24 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-24 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	28	{0}
5eed00e0-0000-4000-8000-000000000047	Học IELTS	2026-11-26 13:00:00+00	2026-11-26 13:36:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-26 12:00:00+00	00:36:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-26 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	30	{15}
5eed00e0-0000-4000-8000-000000000048	Deep work: Đồ án tốt nghiệp	2026-11-26 02:00:00+00	2026-11-26 03:01:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-26 01:00:00+00	01:01:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-26 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	30	{15}
5eed00e0-0000-4000-8000-000000000049	Thiền 10 phút	2026-11-25 23:50:00+00	2026-11-26 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-25 22:50:00+00	00:12:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-25 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	30	{0}
5eed00e0-0000-4000-8000-00000000004a	Gym	2026-11-26 10:30:00+00	2026-11-26 11:25:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-11-26 09:30:00+00	00:55:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-26 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	30	{30}
5eed00e0-0000-4000-8000-00000000004b	Chạy bộ buổi sáng	2026-11-26 23:00:00+00	2026-11-26 23:35:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-26 22:00:00+00	00:35:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-26 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	32	{15}
5eed00e0-0000-4000-8000-00000000004c	Deep work: Đồ án tốt nghiệp	2026-11-27 02:00:00+00	2026-11-27 03:18:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-27 01:00:00+00	01:18:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-27 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	32	{15}
5eed00e0-0000-4000-8000-00000000004d	Thiền 10 phút	2026-11-26 23:50:00+00	2026-11-27 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-26 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-26 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	32	{0}
5eed00e0-0000-4000-8000-00000000004e	Đọc sách	2026-11-28 14:30:00+00	2026-11-28 15:00:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-28 13:30:00+00	00:30:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-28 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	34	{5}
5eed00e0-0000-4000-8000-00000000004f	Thiền 10 phút	2026-11-27 23:50:00+00	2026-11-28 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-27 22:50:00+00	00:11:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-27 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	34	{0}
5eed00e0-0000-4000-8000-000000000050	Gym	2026-11-28 10:30:00+00	2026-11-28 11:19:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-11-28 09:30:00+00	00:49:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-28 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	34	{30}
5eed00e0-0000-4000-8000-000000000051	Thiền 10 phút	2026-11-28 23:50:00+00	2026-11-29 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-28 22:50:00+00	00:09:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-28 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	36	{0}
5eed00e0-0000-4000-8000-000000000052	Chạy bộ buổi sáng	2026-11-29 23:00:00+00	2026-11-29 23:45:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-11-29 22:00:00+00	00:45:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-29 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	38	{15}
5eed00e0-0000-4000-8000-000000000053	Học IELTS	2026-11-30 13:00:00+00	2026-11-30 13:35:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-11-30 12:00:00+00	00:35:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-11-30 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	38	{15}
5eed00e0-0000-4000-8000-000000000054	Đọc sách	2026-11-30 14:30:00+00	2026-11-30 14:48:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-11-30 13:30:00+00	00:18:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-11-30 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	38	{5}
5eed00e0-0000-4000-8000-000000000055	Deep work: Đồ án tốt nghiệp	2026-11-30 02:00:00+00	2026-11-30 03:34:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-11-30 01:00:00+00	01:34:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-11-30 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	38	{15}
5eed00e0-0000-4000-8000-000000000056	Thiền 10 phút	2026-11-29 23:50:00+00	2026-11-30 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-11-29 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-11-29 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	38	{0}
5eed00e0-0000-4000-8000-000000000057	Học IELTS	2026-12-01 13:00:00+00	2026-12-01 13:33:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-01 12:00:00+00	00:33:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-01 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	40	{15}
5eed00e0-0000-4000-8000-000000000058	Đọc sách	2026-12-01 14:30:00+00	2026-12-01 15:00:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-01 13:30:00+00	00:30:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-01 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	40	{5}
5eed00e0-0000-4000-8000-000000000059	Gym	2026-12-01 10:30:00+00	2026-12-01 11:19:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-12-01 09:30:00+00	00:49:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-01 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	40	{30}
5eed00e0-0000-4000-8000-00000000005a	Chạy bộ buổi sáng	2026-12-01 23:00:00+00	2026-12-01 23:35:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-12-01 22:00:00+00	00:35:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-01 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	42	{15}
5eed00e0-0000-4000-8000-00000000005b	Học IELTS	2026-12-02 13:00:00+00	2026-12-02 13:39:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-02 12:00:00+00	00:39:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-02 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	42	{15}
5eed00e0-0000-4000-8000-00000000005c	Đọc sách	2026-12-02 14:30:00+00	2026-12-02 14:55:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-02 13:30:00+00	00:25:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-02 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	42	{5}
5eed00e0-0000-4000-8000-00000000005d	Thiền 10 phút	2026-12-01 23:50:00+00	2026-12-02 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-01 22:50:00+00	00:13:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-01 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	42	{0}
5eed00e0-0000-4000-8000-00000000005e	Học IELTS	2026-12-03 13:00:00+00	2026-12-03 13:35:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-03 12:00:00+00	00:35:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-03 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	44	{15}
5eed00e0-0000-4000-8000-00000000005f	Đọc sách	2026-12-03 14:30:00+00	2026-12-03 14:48:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-03 13:30:00+00	00:18:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-03 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	44	{5}
5eed00e0-0000-4000-8000-000000000060	Thiền 10 phút	2026-12-02 23:50:00+00	2026-12-03 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-02 22:50:00+00	00:09:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-02 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	44	{0}
5eed00e0-0000-4000-8000-000000000061	Gym	2026-12-03 10:30:00+00	2026-12-03 11:28:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-12-03 09:30:00+00	00:58:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-03 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	44	{30}
5eed00e0-0000-4000-8000-000000000062	Chạy bộ buổi sáng	2026-12-03 23:00:00+00	2026-12-03 23:35:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-12-03 22:00:00+00	00:35:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-03 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	46	{15}
5eed00e0-0000-4000-8000-000000000063	Deep work: Đồ án tốt nghiệp	2026-12-04 02:00:00+00	2026-12-04 03:30:00+00	5eed00a0-0000-4000-8000-000000000004	f	2026-12-04 01:00:00+00	\N	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-12-04 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	0	{15}
5eed00e0-0000-4000-8000-000000000064	Thiền 10 phút	2026-12-03 23:50:00+00	2026-12-04 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-03 22:50:00+00	00:11:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-03 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	46	{0}
5eed00e0-0000-4000-8000-000000000065	Học IELTS	2026-12-06 03:00:00+00	2026-12-06 03:37:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-05 12:00:00+00	00:37:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-05 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	50	{15}
5eed00e0-0000-4000-8000-000000000066	Đọc sách	2026-12-05 14:30:00+00	2026-12-05 14:46:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-05 13:30:00+00	00:16:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-05 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	48	{5}
5eed00e0-0000-4000-8000-000000000067	Thiền 10 phút	2026-12-04 23:50:00+00	2026-12-05 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-04 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-04 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	48	{0}
5eed00e0-0000-4000-8000-000000000068	Gym	2026-12-05 10:30:00+00	2026-12-05 11:26:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-12-05 09:30:00+00	00:56:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-05 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	48	{30}
5eed00e0-0000-4000-8000-000000000069	Đọc sách	2026-12-06 14:30:00+00	2026-12-06 14:59:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-06 13:30:00+00	00:29:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-06 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	50	{5}
5eed00e0-0000-4000-8000-00000000006a	Thiền 10 phút	2026-12-05 23:50:00+00	2026-12-06 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-05 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-05 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	50	{0}
5eed00e0-0000-4000-8000-00000000006b	Chạy bộ buổi sáng	2026-12-06 23:00:00+00	2026-12-06 23:41:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-12-06 22:00:00+00	00:41:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-06 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	52	{15}
5eed00e0-0000-4000-8000-00000000006c	Học IELTS	2026-12-07 13:00:00+00	2026-12-07 13:32:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-07 12:00:00+00	00:32:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-07 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	52	{15}
5eed00e0-0000-4000-8000-00000000006d	Đọc sách	2026-12-07 14:30:00+00	2026-12-07 14:48:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-07 13:30:00+00	00:18:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-07 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	52	{5}
5eed00e0-0000-4000-8000-00000000006e	Deep work: Đồ án tốt nghiệp	2026-12-07 02:00:00+00	2026-12-07 03:28:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-12-07 01:00:00+00	01:28:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-12-07 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	52	{15}
5eed00e0-0000-4000-8000-00000000006f	Thiền 10 phút	2026-12-06 23:50:00+00	2026-12-07 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-06 22:50:00+00	00:13:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-06 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	52	{0}
5eed00e0-0000-4000-8000-000000000070	Học IELTS	2026-12-08 13:00:00+00	2026-12-08 13:50:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-08 12:00:00+00	00:50:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-08 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	54	{15}
5eed00e0-0000-4000-8000-000000000071	Đọc sách	2026-12-08 14:30:00+00	2026-12-08 14:52:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-08 13:30:00+00	00:22:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-08 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	54	{5}
5eed00e0-0000-4000-8000-000000000072	Thiền 10 phút	2026-12-07 23:50:00+00	2026-12-08 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-07 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-07 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	54	{0}
5eed00e0-0000-4000-8000-000000000073	Chạy bộ buổi sáng	2026-12-08 23:00:00+00	2026-12-08 23:41:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-12-08 22:00:00+00	00:41:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-08 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	56	{15}
5eed00e0-0000-4000-8000-000000000074	Học IELTS	2026-12-09 13:00:00+00	2026-12-09 13:40:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-09 12:00:00+00	00:40:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-09 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	56	{15}
5eed00e0-0000-4000-8000-000000000075	Đọc sách	2026-12-09 14:30:00+00	2026-12-09 14:59:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-09 13:30:00+00	00:29:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-09 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	56	{5}
5eed00e0-0000-4000-8000-000000000076	Deep work: Đồ án tốt nghiệp	2026-12-09 02:00:00+00	2026-12-09 03:14:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-12-09 01:00:00+00	01:14:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-12-09 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	56	{15}
5eed00e0-0000-4000-8000-000000000077	Thiền 10 phút	2026-12-08 23:50:00+00	2026-12-09 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-08 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-08 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	56	{0}
5eed00e0-0000-4000-8000-000000000078	Học IELTS	2026-12-10 13:00:00+00	2026-12-10 13:32:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-10 12:00:00+00	00:32:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-10 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	58	{15}
5eed00e0-0000-4000-8000-000000000079	Đọc sách	2026-12-10 14:30:00+00	2026-12-10 14:58:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-10 13:30:00+00	00:28:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-10 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	58	{5}
5eed00e0-0000-4000-8000-00000000007a	Deep work: Đồ án tốt nghiệp	2026-12-10 07:00:00+00	2026-12-10 07:58:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-12-10 01:00:00+00	00:58:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-12-10 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	58	{15}
5eed00e0-0000-4000-8000-00000000007b	Thiền 10 phút	2026-12-09 23:50:00+00	2026-12-10 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-09 22:50:00+00	00:13:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-09 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	58	{0}
5eed00e0-0000-4000-8000-00000000007c	Gym	2026-12-10 10:30:00+00	2026-12-10 11:36:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-12-10 09:30:00+00	01:06:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-10 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	58	{30}
5eed00e0-0000-4000-8000-00000000007d	Chạy bộ buổi sáng	2026-12-10 23:00:00+00	2026-12-10 23:44:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-12-10 22:00:00+00	00:44:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-10 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	60	{15}
5eed00e0-0000-4000-8000-00000000007e	Học IELTS	2026-12-11 13:00:00+00	2026-12-11 13:45:00+00	5eed00a0-0000-4000-8000-000000000002	f	2026-12-11 12:00:00+00	\N	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-11 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	0	{15}
5eed00e0-0000-4000-8000-00000000007f	Đọc sách	2026-12-11 14:30:00+00	2026-12-11 14:51:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-11 13:30:00+00	00:21:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-11 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	60	{5}
5eed00e0-0000-4000-8000-000000000080	Thiền 10 phút	2026-12-10 23:50:00+00	2026-12-11 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-10 22:50:00+00	00:14:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-10 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	60	{0}
5eed00e0-0000-4000-8000-000000000081	Học IELTS	2026-12-12 13:00:00+00	2026-12-12 13:38:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-12 12:00:00+00	00:38:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-12 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	62	{15}
5eed00e0-0000-4000-8000-000000000082	Đọc sách	2026-12-12 14:30:00+00	2026-12-12 15:00:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-12 13:30:00+00	00:30:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-12 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	62	{5}
5eed00e0-0000-4000-8000-000000000083	Thiền 10 phút	2026-12-11 23:50:00+00	2026-12-12 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-11 22:50:00+00	00:13:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-11 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	62	{0}
5eed00e0-0000-4000-8000-000000000084	Gym	2026-12-12 10:30:00+00	2026-12-12 11:20:00+00	5eed00a0-0000-4000-8000-000000000006	t	2026-12-12 09:30:00+00	00:50:00	01:00:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-12 10:30:00+00	5eed00e0-0000-4000-8000-000000000006	\N	\N	62	{30}
5eed00e0-0000-4000-8000-000000000085	Đọc sách	2026-12-13 14:30:00+00	2026-12-13 14:46:00+00	5eed00a0-0000-4000-8000-000000000003	t	2026-12-13 13:30:00+00	00:16:00	00:20:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004	\N	2026-12-13 14:30:00+00	5eed00e0-0000-4000-8000-000000000003	\N	\N	64	{5}
5eed00e0-0000-4000-8000-000000000086	Thiền 10 phút	2026-12-12 23:50:00+00	2026-12-13 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-12 22:50:00+00	00:10:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-12 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	64	{0}
5eed00e0-0000-4000-8000-000000000087	Chạy bộ buổi sáng	2026-12-13 23:00:00+00	2026-12-13 23:34:00+00	5eed00a0-0000-4000-8000-000000000001	t	2026-12-13 22:00:00+00	00:34:00	00:40:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-13 23:00:00+00	5eed00e0-0000-4000-8000-000000000001	\N	\N	66	{15}
5eed00e0-0000-4000-8000-000000000088	Học IELTS	2026-12-14 13:00:00+00	2026-12-14 13:34:00+00	5eed00a0-0000-4000-8000-000000000002	t	2026-12-14 12:00:00+00	00:34:00	00:45:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002	\N	2026-12-14 13:00:00+00	5eed00e0-0000-4000-8000-000000000002	\N	\N	66	{15}
5eed00e0-0000-4000-8000-000000000089	Deep work: Đồ án tốt nghiệp	2026-12-14 02:00:00+00	2026-12-14 03:20:00+00	5eed00a0-0000-4000-8000-000000000004	t	2026-12-14 01:00:00+00	01:20:00	01:30:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003	\N	2026-12-14 02:00:00+00	5eed00e0-0000-4000-8000-000000000004	\N	\N	66	{15}
5eed00e0-0000-4000-8000-00000000008a	Thiền 10 phút	2026-12-13 23:50:00+00	2026-12-14 00:05:00+00	5eed00a0-0000-4000-8000-000000000005	t	2026-12-13 22:50:00+00	00:14:00	00:10:00	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001	\N	2026-12-13 23:50:00+00	5eed00e0-0000-4000-8000-000000000005	\N	\N	66	{0}
\.


--
-- Data for Name: GoogleCalendarChannels; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."GoogleCalendarChannels" ("Id", "ResourceId", "UserId", "Expiration") FROM stdin;
\.


--
-- Data for Name: GoogleCalendarOutboxes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."GoogleCalendarOutboxes" ("Id", "UserId", "EventId", "GoogleEventId", "Action", "Payload", "CreatedAt", "ProcessedAt", "Error", "RetryCount") FROM stdin;
\.


--
-- Data for Name: GoogleCalendarSyncCaches; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."GoogleCalendarSyncCaches" ("Id", "UserId", "SyncedFrom", "SyncedTo", "LastSyncedAt") FROM stdin;
\.


--
-- Data for Name: HabitTasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."HabitTasks" ("Id", "HabitId", "Title", "Description", "Order", "Priority", "EstimatedMinutes", "CreatedAt") FROM stdin;
5eed00b0-0000-4000-8000-000000000001	5eed00a0-0000-4000-8000-000000000001	Khởi động	\N	0	1	5	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000002	5eed00a0-0000-4000-8000-000000000001	Chạy 5 km	\N	1	1	30	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000003	5eed00a0-0000-4000-8000-000000000001	Giãn cơ	\N	2	1	5	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000004	5eed00a0-0000-4000-8000-000000000002	Từ vựng Cambridge 16	\N	0	1	15	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000005	5eed00a0-0000-4000-8000-000000000002	Listening section 3–4	\N	1	1	15	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000006	5eed00a0-0000-4000-8000-000000000002	Speaking part 2	\N	2	1	15	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000007	5eed00a0-0000-4000-8000-000000000004	Review pull request	\N	0	1	20	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000008	5eed00a0-0000-4000-8000-000000000004	Làm tính năng	\N	1	1	50	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-000000000009	5eed00a0-0000-4000-8000-000000000004	Viết báo cáo	\N	2	1	20	2026-11-01 15:05:00+00
5eed00b0-0000-4000-8000-00000000000a	5eed00a0-0000-4000-8000-000000000006	Khởi động	\N	0	1	10	2026-11-16 15:05:00+00
5eed00b0-0000-4000-8000-00000000000b	5eed00a0-0000-4000-8000-000000000006	Bài chính	\N	1	1	40	2026-11-16 15:05:00+00
5eed00b0-0000-4000-8000-00000000000c	5eed00a0-0000-4000-8000-000000000006	Cardio	\N	2	1	10	2026-11-16 15:05:00+00
\.


--
-- Data for Name: Habits; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Habits" ("Id", "Name", "TargetDays", "CreatedAt", "CurrentStreak", "LongestStreak", "UserId", "CategoryId") FROM stdin;
5eed00a0-0000-4000-8000-000000000001	Chạy bộ buổi sáng	{1,3,5}	2026-11-01 15:05:00+00	1	1	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001
5eed00a0-0000-4000-8000-000000000002	Học IELTS	{1,2,3,4,5,6}	2026-11-01 15:05:00+00	1	6	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000002
5eed00a0-0000-4000-8000-000000000003	Đọc sách	{1,2,3,4,5,6,7}	2026-11-01 15:05:00+00	9	9	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000004
5eed00a0-0000-4000-8000-000000000004	Deep work: Đồ án tốt nghiệp	{1,2,3,4,5}	2026-11-01 15:05:00+00	1	5	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000003
5eed00a0-0000-4000-8000-000000000005	Thiền 10 phút	{1,2,3,4,5,6,7}	2026-11-22 15:05:00+00	13	13	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001
5eed00a0-0000-4000-8000-000000000006	Gym	{2,4,6}	2026-11-16 15:05:00+00	0	1	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	5eed00c0-0000-4000-8000-000000000001
\.


--
-- Data for Name: SquadChatMessages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadChatMessages" ("Id", "SquadId", "SenderUserId", "Message", "SentAt", "IsSystemMessage") FROM stdin;
\.


--
-- Data for Name: SquadEventCheckIns; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadEventCheckIns" ("Id", "SquadEventId", "UserId", "OccurrenceDate", "CompletedAt", "AwardedXp") FROM stdin;
\.


--
-- Data for Name: SquadEventTaskChecks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadEventTaskChecks" ("Id", "SquadEventTaskId", "UserId", "OccurrenceDate", "CheckedAt") FROM stdin;
\.


--
-- Data for Name: SquadEventTasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadEventTasks" ("Id", "SquadEventId", "Title", "Description", "Priority", "EstimatedMinutes", "Order") FROM stdin;
13642898-1a36-43c8-a7ab-e53d09d2dc50	c5d50cbf-4d9f-4351-b86c-c0a0f63b490e	Ghi âm và góp ý	\N	1	\N	1
5c0875bb-5698-4a98-b96f-15b63b4302e7	c5d50cbf-4d9f-4351-b86c-c0a0f63b490e	Chuẩn bị chủ đề	\N	1	\N	0
3d216beb-ab1a-4d33-92e3-6b4f2d8391fa	7df11a05-6a11-43b3-b81a-2591bc6ca4cb	Ghi âm và góp ý	\N	1	\N	1
ceafbf9d-3756-4b33-b1c3-d8b0d6d32f1f	7df11a05-6a11-43b3-b81a-2591bc6ca4cb	Chuẩn bị chủ đề	\N	1	\N	0
\.


--
-- Data for Name: SquadEvents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadEvents" ("Id", "SquadId", "CreatedByUserId", "Title", "StartTime", "EndTime", "RecurrenceRule", "RecurrenceExceptionDates", "CategoryId", "ReminderMinutesBefore", "CreatedAt", "UpdatedAt") FROM stdin;
c5d50cbf-4d9f-4351-b86c-c0a0f63b490e	1d39d28c-e73d-4f6a-aaa5-12fe0d5a6faf	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	Luyện Speaking cùng nhóm	2026-12-14 12:00:00+00	2026-12-14 13:00:00+00	RRULE:FREQ=DAILY	\N	\N	{15}	2026-12-14 14:33:03.336809+00	2026-12-14 14:33:03.336809+00
7df11a05-6a11-43b3-b81a-2591bc6ca4cb	1d39d28c-e73d-4f6a-aaa5-12fe0d5a6faf	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	Chữa đề Writing	2026-12-14 08:00:00+00	2026-12-14 09:00:00+00	RRULE:FREQ=WEEKLY;BYDAY=TU,TH,SA	\N	\N	{15}	2026-12-14 14:33:03.670107+00	2026-12-14 14:33:03.670107+00
\.


--
-- Data for Name: SquadMembers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadMembers" ("SquadId", "UserId", "Role", "JoinedAt", "IsApproved", "IsMuted", "Nickname", "XpContributionEnabled") FROM stdin;
1d39d28c-e73d-4f6a-aaa5-12fe0d5a6faf	d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	Leader	2026-12-14 14:33:02.689601+00	t	f	\N	t
1d39d28c-e73d-4f6a-aaa5-12fe0d5a6faf	3bf4db53-d0ef-4916-b103-23e2a6a0832d	Member	2026-12-14 14:33:03.116578+00	t	f	\N	t
1d39d28c-e73d-4f6a-aaa5-12fe0d5a6faf	4dd5113e-b490-4848-9e53-d085cce6b409	Member	2026-12-14 14:33:03.243268+00	t	f	\N	t
\.


--
-- Data for Name: SquadXpGrants; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SquadXpGrants" ("Id", "SquadId", "UserId", "Source", "Xp", "GrantedAt") FROM stdin;
\.


--
-- Data for Name: Squads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Squads" ("Id", "Name", "RequireApproval", "TotalSquadXP", "UnlockedHeatmapColor", "CreatedAt", "MaxMembers") FROM stdin;
1d39d28c-e73d-4f6a-aaa5-12fe0d5a6faf	Nhóm IELTS 7.0	f	0	#22c55e	2026-12-14 14:33:02.592395+00	5
\.


--
-- Data for Name: UserAiSettings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."UserAiSettings" ("UserId", "AssistantEnabled", "AlwaysConfirm", "ConsentedAt", "UpdatedAt") FROM stdin;
d73ec760-3cde-4614-a0a0-cbb8cc83e0e1	t	f	2026-12-14 14:33:01+00	2026-12-14 14:33:01+00
\.


--
-- Data for Name: __EFMigrationsHistory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."__EFMigrationsHistory" ("MigrationId", "ProductVersion") FROM stdin;
20260719165806_InitialCreate	10.0.10
20260719213750_AddStreaksToHabit	10.0.10
20260719222814_AddTimeTrackingToEvents	10.0.10
20260720000325_AddIdentityAndAuth	10.0.10
20260720000956_AddSquads	10.0.10
20260722082653_AddProfileFields	10.0.10
20260722084726_UpdateProfileFields	10.0.10
20260722131820_AddHabitTasks	10.0.10
20260723021834_AddEventCategory	10.0.10
20260723092756_UpdateHabitToUseEventCategory	10.0.10
20260723174535_UpdateHabitCategoryOnDeleteSetNull	10.0.10
20260724033232_UpdateSquadsForChatAndCustomLimits	10.0.10
20260729152701_AddGoogleCalendarSync	10.0.10
20260729170200_AddEventRecurrence	10.0.10
20260730141912_AddGoogleCalendarSyncCache	10.0.10
20260730192318_AddGoogleCalendarOutboxAndChannel	10.0.10
20260909153849_AddAwardedXpToEvent	10.0.10
20260910074801_AddEventReminders	10.0.10
20260911164432_AddOneEventPerSeriesDayIndex	10.0.10
20260928054721_AddAssistant	10.0.10
20260928074252_AddAssistantProposals	10.0.10
20260928095508_AddAssistantProposalKinds	10.0.10
20260929033653_AddSquadCalendar	10.0.10
20260929162434_AddSquadEventTasks	10.0.10
20260929173146_AddSquadXpGrants	10.0.10
\.


--
-- Name: AspNetRoleClaims_Id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public."AspNetRoleClaims_Id_seq"', 1, false);


--
-- Name: AspNetUserClaims_Id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public."AspNetUserClaims_Id_seq"', 1, false);


--
-- Name: AspNetRoleClaims PK_AspNetRoleClaims; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetRoleClaims"
    ADD CONSTRAINT "PK_AspNetRoleClaims" PRIMARY KEY ("Id");


--
-- Name: AspNetRoles PK_AspNetRoles; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetRoles"
    ADD CONSTRAINT "PK_AspNetRoles" PRIMARY KEY ("Id");


--
-- Name: AspNetUserClaims PK_AspNetUserClaims; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserClaims"
    ADD CONSTRAINT "PK_AspNetUserClaims" PRIMARY KEY ("Id");


--
-- Name: AspNetUserLogins PK_AspNetUserLogins; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserLogins"
    ADD CONSTRAINT "PK_AspNetUserLogins" PRIMARY KEY ("LoginProvider", "ProviderKey");


--
-- Name: AspNetUserRoles PK_AspNetUserRoles; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserRoles"
    ADD CONSTRAINT "PK_AspNetUserRoles" PRIMARY KEY ("UserId", "RoleId");


--
-- Name: AspNetUserTokens PK_AspNetUserTokens; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserTokens"
    ADD CONSTRAINT "PK_AspNetUserTokens" PRIMARY KEY ("UserId", "LoginProvider", "Name");


--
-- Name: AspNetUsers PK_AspNetUsers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUsers"
    ADD CONSTRAINT "PK_AspNetUsers" PRIMARY KEY ("Id");


--
-- Name: AssistantConversations PK_AssistantConversations; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssistantConversations"
    ADD CONSTRAINT "PK_AssistantConversations" PRIMARY KEY ("Id");


--
-- Name: AssistantMessages PK_AssistantMessages; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssistantMessages"
    ADD CONSTRAINT "PK_AssistantMessages" PRIMARY KEY ("Id");


--
-- Name: AssistantProposals PK_AssistantProposals; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssistantProposals"
    ADD CONSTRAINT "PK_AssistantProposals" PRIMARY KEY ("Id");


--
-- Name: EventCategories PK_EventCategories; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."EventCategories"
    ADD CONSTRAINT "PK_EventCategories" PRIMARY KEY ("Id");


--
-- Name: EventTasks PK_EventTasks; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."EventTasks"
    ADD CONSTRAINT "PK_EventTasks" PRIMARY KEY ("Id");


--
-- Name: Events PK_Events; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Events"
    ADD CONSTRAINT "PK_Events" PRIMARY KEY ("Id");


--
-- Name: GoogleCalendarChannels PK_GoogleCalendarChannels; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."GoogleCalendarChannels"
    ADD CONSTRAINT "PK_GoogleCalendarChannels" PRIMARY KEY ("Id");


--
-- Name: GoogleCalendarOutboxes PK_GoogleCalendarOutboxes; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."GoogleCalendarOutboxes"
    ADD CONSTRAINT "PK_GoogleCalendarOutboxes" PRIMARY KEY ("Id");


--
-- Name: GoogleCalendarSyncCaches PK_GoogleCalendarSyncCaches; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."GoogleCalendarSyncCaches"
    ADD CONSTRAINT "PK_GoogleCalendarSyncCaches" PRIMARY KEY ("Id");


--
-- Name: HabitTasks PK_HabitTasks; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."HabitTasks"
    ADD CONSTRAINT "PK_HabitTasks" PRIMARY KEY ("Id");


--
-- Name: Habits PK_Habits; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Habits"
    ADD CONSTRAINT "PK_Habits" PRIMARY KEY ("Id");


--
-- Name: SquadChatMessages PK_SquadChatMessages; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadChatMessages"
    ADD CONSTRAINT "PK_SquadChatMessages" PRIMARY KEY ("Id");


--
-- Name: SquadEventCheckIns PK_SquadEventCheckIns; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEventCheckIns"
    ADD CONSTRAINT "PK_SquadEventCheckIns" PRIMARY KEY ("Id");


--
-- Name: SquadEventTaskChecks PK_SquadEventTaskChecks; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEventTaskChecks"
    ADD CONSTRAINT "PK_SquadEventTaskChecks" PRIMARY KEY ("Id");


--
-- Name: SquadEventTasks PK_SquadEventTasks; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEventTasks"
    ADD CONSTRAINT "PK_SquadEventTasks" PRIMARY KEY ("Id");


--
-- Name: SquadEvents PK_SquadEvents; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEvents"
    ADD CONSTRAINT "PK_SquadEvents" PRIMARY KEY ("Id");


--
-- Name: SquadMembers PK_SquadMembers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadMembers"
    ADD CONSTRAINT "PK_SquadMembers" PRIMARY KEY ("SquadId", "UserId");


--
-- Name: SquadXpGrants PK_SquadXpGrants; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadXpGrants"
    ADD CONSTRAINT "PK_SquadXpGrants" PRIMARY KEY ("Id");


--
-- Name: Squads PK_Squads; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Squads"
    ADD CONSTRAINT "PK_Squads" PRIMARY KEY ("Id");


--
-- Name: UserAiSettings PK_UserAiSettings; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."UserAiSettings"
    ADD CONSTRAINT "PK_UserAiSettings" PRIMARY KEY ("UserId");


--
-- Name: __EFMigrationsHistory PK___EFMigrationsHistory; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."__EFMigrationsHistory"
    ADD CONSTRAINT "PK___EFMigrationsHistory" PRIMARY KEY ("MigrationId");


--
-- Name: EmailIndex; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "EmailIndex" ON public."AspNetUsers" USING btree ("NormalizedEmail");


--
-- Name: IX_AspNetRoleClaims_RoleId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_AspNetRoleClaims_RoleId" ON public."AspNetRoleClaims" USING btree ("RoleId");


--
-- Name: IX_AspNetUserClaims_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_AspNetUserClaims_UserId" ON public."AspNetUserClaims" USING btree ("UserId");


--
-- Name: IX_AspNetUserLogins_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_AspNetUserLogins_UserId" ON public."AspNetUserLogins" USING btree ("UserId");


--
-- Name: IX_AspNetUserRoles_RoleId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_AspNetUserRoles_RoleId" ON public."AspNetUserRoles" USING btree ("RoleId");


--
-- Name: IX_AssistantConversations_UserId_UpdatedAt; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_AssistantConversations_UserId_UpdatedAt" ON public."AssistantConversations" USING btree ("UserId", "UpdatedAt");


--
-- Name: IX_AssistantMessages_ConversationId_Sequence; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_AssistantMessages_ConversationId_Sequence" ON public."AssistantMessages" USING btree ("ConversationId", "Sequence");


--
-- Name: IX_AssistantProposals_ConversationId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_AssistantProposals_ConversationId" ON public."AssistantProposals" USING btree ("ConversationId");


--
-- Name: IX_EventCategories_SquadId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_EventCategories_SquadId" ON public."EventCategories" USING btree ("SquadId");


--
-- Name: IX_EventCategories_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_EventCategories_UserId" ON public."EventCategories" USING btree ("UserId");


--
-- Name: IX_EventTasks_EventId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_EventTasks_EventId" ON public."EventTasks" USING btree ("EventId");


--
-- Name: IX_Events_CategoryId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_Events_CategoryId" ON public."Events" USING btree ("CategoryId");


--
-- Name: IX_Events_ParentEventId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_Events_ParentEventId" ON public."Events" USING btree ("ParentEventId");


--
-- Name: IX_Events_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_Events_UserId" ON public."Events" USING btree ("UserId");


--
-- Name: IX_GoogleCalendarChannels_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_GoogleCalendarChannels_UserId" ON public."GoogleCalendarChannels" USING btree ("UserId");


--
-- Name: IX_GoogleCalendarOutboxes_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_GoogleCalendarOutboxes_UserId" ON public."GoogleCalendarOutboxes" USING btree ("UserId");


--
-- Name: IX_GoogleCalendarSyncCaches_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_GoogleCalendarSyncCaches_UserId" ON public."GoogleCalendarSyncCaches" USING btree ("UserId");


--
-- Name: IX_HabitTasks_HabitId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_HabitTasks_HabitId" ON public."HabitTasks" USING btree ("HabitId");


--
-- Name: IX_Habits_CategoryId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_Habits_CategoryId" ON public."Habits" USING btree ("CategoryId");


--
-- Name: IX_Habits_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_Habits_UserId" ON public."Habits" USING btree ("UserId");


--
-- Name: IX_SquadChatMessages_SenderUserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_SquadChatMessages_SenderUserId" ON public."SquadChatMessages" USING btree ("SenderUserId");


--
-- Name: IX_SquadChatMessages_SquadId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_SquadChatMessages_SquadId" ON public."SquadChatMessages" USING btree ("SquadId");


--
-- Name: IX_SquadEventTasks_SquadEventId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_SquadEventTasks_SquadEventId" ON public."SquadEventTasks" USING btree ("SquadEventId");


--
-- Name: IX_SquadEvents_SquadId_StartTime; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_SquadEvents_SquadId_StartTime" ON public."SquadEvents" USING btree ("SquadId", "StartTime");


--
-- Name: IX_SquadMembers_UserId; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_SquadMembers_UserId" ON public."SquadMembers" USING btree ("UserId");


--
-- Name: IX_SquadXpGrants_SquadId_UserId_Source; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_SquadXpGrants_SquadId_UserId_Source" ON public."SquadXpGrants" USING btree ("SquadId", "UserId", "Source");


--
-- Name: IX_SquadXpGrants_UserId_Source; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_SquadXpGrants_UserId_Source" ON public."SquadXpGrants" USING btree ("UserId", "Source");


--
-- Name: RoleNameIndex; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "RoleNameIndex" ON public."AspNetRoles" USING btree ("NormalizedName");


--
-- Name: UX_Events_ParentEventId_ExceptionMinute; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "UX_Events_ParentEventId_ExceptionMinute" ON public."Events" USING btree ("ParentEventId", date_trunc('minute'::text, ("ExceptionDate" AT TIME ZONE 'UTC'::text))) WHERE ("ParentEventId" IS NOT NULL);


--
-- Name: UX_SquadEventCheckIns_Event_User_Date; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "UX_SquadEventCheckIns_Event_User_Date" ON public."SquadEventCheckIns" USING btree ("SquadEventId", "UserId", "OccurrenceDate");


--
-- Name: UX_SquadEventTaskChecks_Task_User_Date; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "UX_SquadEventTaskChecks_Task_User_Date" ON public."SquadEventTaskChecks" USING btree ("SquadEventTaskId", "UserId", "OccurrenceDate");


--
-- Name: UserNameIndex; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "UserNameIndex" ON public."AspNetUsers" USING btree ("NormalizedUserName");


--
-- Name: AspNetRoleClaims FK_AspNetRoleClaims_AspNetRoles_RoleId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetRoleClaims"
    ADD CONSTRAINT "FK_AspNetRoleClaims_AspNetRoles_RoleId" FOREIGN KEY ("RoleId") REFERENCES public."AspNetRoles"("Id") ON DELETE CASCADE;


--
-- Name: AspNetUserClaims FK_AspNetUserClaims_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserClaims"
    ADD CONSTRAINT "FK_AspNetUserClaims_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: AspNetUserLogins FK_AspNetUserLogins_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserLogins"
    ADD CONSTRAINT "FK_AspNetUserLogins_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: AspNetUserRoles FK_AspNetUserRoles_AspNetRoles_RoleId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserRoles"
    ADD CONSTRAINT "FK_AspNetUserRoles_AspNetRoles_RoleId" FOREIGN KEY ("RoleId") REFERENCES public."AspNetRoles"("Id") ON DELETE CASCADE;


--
-- Name: AspNetUserRoles FK_AspNetUserRoles_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserRoles"
    ADD CONSTRAINT "FK_AspNetUserRoles_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: AspNetUserTokens FK_AspNetUserTokens_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AspNetUserTokens"
    ADD CONSTRAINT "FK_AspNetUserTokens_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: AssistantConversations FK_AssistantConversations_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssistantConversations"
    ADD CONSTRAINT "FK_AssistantConversations_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: AssistantMessages FK_AssistantMessages_AssistantConversations_ConversationId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssistantMessages"
    ADD CONSTRAINT "FK_AssistantMessages_AssistantConversations_ConversationId" FOREIGN KEY ("ConversationId") REFERENCES public."AssistantConversations"("Id") ON DELETE CASCADE;


--
-- Name: AssistantProposals FK_AssistantProposals_AssistantConversations_ConversationId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssistantProposals"
    ADD CONSTRAINT "FK_AssistantProposals_AssistantConversations_ConversationId" FOREIGN KEY ("ConversationId") REFERENCES public."AssistantConversations"("Id") ON DELETE CASCADE;


--
-- Name: EventCategories FK_EventCategories_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."EventCategories"
    ADD CONSTRAINT "FK_EventCategories_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: EventCategories FK_EventCategories_Squads_SquadId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."EventCategories"
    ADD CONSTRAINT "FK_EventCategories_Squads_SquadId" FOREIGN KEY ("SquadId") REFERENCES public."Squads"("Id") ON DELETE CASCADE;


--
-- Name: EventTasks FK_EventTasks_Events_EventId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."EventTasks"
    ADD CONSTRAINT "FK_EventTasks_Events_EventId" FOREIGN KEY ("EventId") REFERENCES public."Events"("Id") ON DELETE CASCADE;


--
-- Name: Events FK_Events_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Events"
    ADD CONSTRAINT "FK_Events_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id");


--
-- Name: Events FK_Events_EventCategories_CategoryId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Events"
    ADD CONSTRAINT "FK_Events_EventCategories_CategoryId" FOREIGN KEY ("CategoryId") REFERENCES public."EventCategories"("Id") ON DELETE SET NULL;


--
-- Name: Events FK_Events_Events_ParentEventId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Events"
    ADD CONSTRAINT "FK_Events_Events_ParentEventId" FOREIGN KEY ("ParentEventId") REFERENCES public."Events"("Id");


--
-- Name: GoogleCalendarChannels FK_GoogleCalendarChannels_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."GoogleCalendarChannels"
    ADD CONSTRAINT "FK_GoogleCalendarChannels_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: GoogleCalendarOutboxes FK_GoogleCalendarOutboxes_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."GoogleCalendarOutboxes"
    ADD CONSTRAINT "FK_GoogleCalendarOutboxes_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: GoogleCalendarSyncCaches FK_GoogleCalendarSyncCaches_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."GoogleCalendarSyncCaches"
    ADD CONSTRAINT "FK_GoogleCalendarSyncCaches_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: HabitTasks FK_HabitTasks_Habits_HabitId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."HabitTasks"
    ADD CONSTRAINT "FK_HabitTasks_Habits_HabitId" FOREIGN KEY ("HabitId") REFERENCES public."Habits"("Id") ON DELETE CASCADE;


--
-- Name: Habits FK_Habits_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Habits"
    ADD CONSTRAINT "FK_Habits_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id");


--
-- Name: Habits FK_Habits_EventCategories_CategoryId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Habits"
    ADD CONSTRAINT "FK_Habits_EventCategories_CategoryId" FOREIGN KEY ("CategoryId") REFERENCES public."EventCategories"("Id") ON DELETE SET NULL;


--
-- Name: SquadChatMessages FK_SquadChatMessages_AspNetUsers_SenderUserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadChatMessages"
    ADD CONSTRAINT "FK_SquadChatMessages_AspNetUsers_SenderUserId" FOREIGN KEY ("SenderUserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: SquadChatMessages FK_SquadChatMessages_Squads_SquadId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadChatMessages"
    ADD CONSTRAINT "FK_SquadChatMessages_Squads_SquadId" FOREIGN KEY ("SquadId") REFERENCES public."Squads"("Id") ON DELETE CASCADE;


--
-- Name: SquadEventCheckIns FK_SquadEventCheckIns_SquadEvents_SquadEventId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEventCheckIns"
    ADD CONSTRAINT "FK_SquadEventCheckIns_SquadEvents_SquadEventId" FOREIGN KEY ("SquadEventId") REFERENCES public."SquadEvents"("Id") ON DELETE CASCADE;


--
-- Name: SquadEventTaskChecks FK_SquadEventTaskChecks_SquadEventTasks_SquadEventTaskId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEventTaskChecks"
    ADD CONSTRAINT "FK_SquadEventTaskChecks_SquadEventTasks_SquadEventTaskId" FOREIGN KEY ("SquadEventTaskId") REFERENCES public."SquadEventTasks"("Id") ON DELETE CASCADE;


--
-- Name: SquadEventTasks FK_SquadEventTasks_SquadEvents_SquadEventId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEventTasks"
    ADD CONSTRAINT "FK_SquadEventTasks_SquadEvents_SquadEventId" FOREIGN KEY ("SquadEventId") REFERENCES public."SquadEvents"("Id") ON DELETE CASCADE;


--
-- Name: SquadEvents FK_SquadEvents_Squads_SquadId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadEvents"
    ADD CONSTRAINT "FK_SquadEvents_Squads_SquadId" FOREIGN KEY ("SquadId") REFERENCES public."Squads"("Id") ON DELETE CASCADE;


--
-- Name: SquadMembers FK_SquadMembers_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadMembers"
    ADD CONSTRAINT "FK_SquadMembers_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- Name: SquadMembers FK_SquadMembers_Squads_SquadId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadMembers"
    ADD CONSTRAINT "FK_SquadMembers_Squads_SquadId" FOREIGN KEY ("SquadId") REFERENCES public."Squads"("Id") ON DELETE CASCADE;


--
-- Name: SquadXpGrants FK_SquadXpGrants_Squads_SquadId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SquadXpGrants"
    ADD CONSTRAINT "FK_SquadXpGrants_Squads_SquadId" FOREIGN KEY ("SquadId") REFERENCES public."Squads"("Id") ON DELETE CASCADE;


--
-- Name: UserAiSettings FK_UserAiSettings_AspNetUsers_UserId; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."UserAiSettings"
    ADD CONSTRAINT "FK_UserAiSettings_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict TYEzBt8GBoGA91p8DUVbohMJQLMVyfZWbcMAQbJqaa1UX4lXfmJydItCMISED02

