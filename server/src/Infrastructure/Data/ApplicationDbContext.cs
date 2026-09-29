using HabitTracker.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;

namespace HabitTracker.Infrastructure.Data
{
    public class ApplicationDbContext : IdentityDbContext<ApplicationUser>
    {
        /// <summary>
        /// Unique index allowing one event per series and minute of <see cref="Event.ExceptionDate"/>
        /// — one split-off day per day of a series. An expression index, so EF's model does not
        /// know it: it is created in the <c>AddOneEventPerSeriesDayIndex</c> migration, and
        /// <c>EventRepository.TryAddOccurrenceDayAsync</c> recognises its violation by this name.
        /// </summary>
        public const string OneEventPerSeriesDayIndex = "UX_Events_ParentEventId_ExceptionMinute";

        /// <summary>One check-in per member per day of a squad event; see <c>SquadEventRepository.TryAddCheckInAsync</c>.</summary>
        public const string OneCheckInPerMemberDayIndex = "UX_SquadEventCheckIns_Event_User_Date";

        /// <summary>One tick per member per task per day; see <c>SquadEventRepository.TryAddTaskCheckAsync</c>.</summary>
        public const string OneTaskCheckPerMemberDayIndex = "UX_SquadEventTaskChecks_Task_User_Date";

        public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options) : base(options) { }

        public DbSet<Habit> Habits { get; set; } = null!;
        public DbSet<HabitTask> HabitTasks { get; set; } = null!;
        public DbSet<Event> Events { get; set; } = null!;
        public DbSet<EventTask> EventTasks { get; set; } = null!;
        public DbSet<EventCategory> EventCategories { get; set; } = null!;
        public DbSet<GoogleCalendarSyncCache> GoogleCalendarSyncCaches { get; set; } = null!;
        public DbSet<GoogleCalendarOutbox> GoogleCalendarOutboxes { get; set; } = null!;
        public DbSet<GoogleCalendarChannel> GoogleCalendarChannels { get; set; } = null!;


        public DbSet<Squad> Squads { get; set; } = null!;
        public DbSet<SquadMember> SquadMembers { get; set; } = null!;
        public DbSet<SquadChatMessage> SquadChatMessages { get; set; } = null!;
        public DbSet<SquadXpGrant> SquadXpGrants { get; set; } = null!;
        public DbSet<SquadEvent> SquadEvents { get; set; } = null!;
        public DbSet<SquadEventCheckIn> SquadEventCheckIns { get; set; } = null!;
        public DbSet<SquadEventTask> SquadEventTasks { get; set; } = null!;
        public DbSet<SquadEventTaskCheck> SquadEventTaskChecks { get; set; } = null!;

        public DbSet<AssistantConversation> AssistantConversations { get; set; } = null!;
        public DbSet<AssistantMessage> AssistantMessages { get; set; } = null!;
        public DbSet<UserAiSettings> UserAiSettings { get; set; } = null!;
        public DbSet<AssistantProposal> AssistantProposals { get; set; } = null!;

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);
            
            modelBuilder.Entity<SquadMember>()
                .HasKey(sm => new { sm.SquadId, sm.UserId });
            modelBuilder.Entity<Habit>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Name).IsRequired().HasMaxLength(200);
                entity.HasOne(e => e.Category)
                      .WithMany()
                      .HasForeignKey(e => e.CategoryId)
                      .OnDelete(DeleteBehavior.SetNull);
            });

            modelBuilder.Entity<Event>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Title).IsRequired().HasMaxLength(200);
                entity.HasOne(e => e.Category)
                      .WithMany()
                      .HasForeignKey(e => e.CategoryId)
                      .OnDelete(DeleteBehavior.SetNull);
            });

            modelBuilder.Entity<EventCategory>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Name).IsRequired().HasMaxLength(100);
                entity.HasOne(e => e.User)
                      .WithMany()
                      .HasForeignKey(e => e.UserId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasOne(e => e.Squad)
                      .WithMany()
                      .HasForeignKey(e => e.SquadId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<HabitTask>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Title).IsRequired().HasMaxLength(200);
                entity.HasOne(t => t.Habit)
                      .WithMany(h => h.Tasks)
                      .HasForeignKey(t => t.HabitId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<EventTask>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Title).IsRequired().HasMaxLength(200);
                entity.HasOne(t => t.Event)
                      .WithMany(ev => ev.Tasks)
                      .HasForeignKey(t => t.EventId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<SquadXpGrant>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.UserId).IsRequired();
                entity.Property(e => e.Source).IsRequired().HasMaxLength(SquadXpGrant.MaxSourceLength);
                // Deliberately no link to the user: a member who leaves, or deletes their account,
                // leaves their share of the squad's XP behind.
                entity.HasOne(e => e.Squad)
                      .WithMany()
                      .HasForeignKey(e => e.SquadId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasIndex(e => new { e.UserId, e.Source });
                entity.HasIndex(e => new { e.SquadId, e.UserId, e.Source }).IsUnique();
            });

            modelBuilder.Entity<SquadChatMessage>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Message).IsRequired().HasMaxLength(SquadChatMessage.MaxMessageLength);
                entity.HasOne(e => e.Squad)
                      .WithMany()
                      .HasForeignKey(e => e.SquadId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasOne(e => e.Sender)
                      .WithMany()
                      .HasForeignKey(e => e.SenderUserId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<GoogleCalendarSyncCache>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasOne(e => e.User)
                      .WithMany()
                      .HasForeignKey(e => e.UserId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<GoogleCalendarOutbox>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasOne(e => e.User)
                      .WithMany()
                      .HasForeignKey(e => e.UserId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<GoogleCalendarChannel>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasOne(e => e.User)
                      .WithMany()
                      .HasForeignKey(e => e.UserId)
                      .OnDelete(DeleteBehavior.Cascade);
            });

            modelBuilder.Entity<AssistantConversation>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.UserId).IsRequired();
                entity.HasOne(e => e.User)
                      .WithMany()
                      .HasForeignKey(e => e.UserId)
                      .OnDelete(DeleteBehavior.Cascade);
                // "My recent conversations".
                entity.HasIndex(e => new { e.UserId, e.UpdatedAt });
            });

            modelBuilder.Entity<AssistantMessage>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Role).IsRequired().HasMaxLength(16);
                entity.Property(e => e.ToolCallId).HasMaxLength(128);
                entity.Property(e => e.ToolName).HasMaxLength(64);
                entity.HasOne(e => e.Conversation)
                      .WithMany(c => c.Messages)
                      .HasForeignKey(e => e.ConversationId)
                      .OnDelete(DeleteBehavior.Cascade);
                // Order within a conversation, and a guard against two writers numbering the same slot.
                entity.HasIndex(e => new { e.ConversationId, e.Sequence }).IsUnique();
            });

            modelBuilder.Entity<AssistantProposal>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.UserId).IsRequired();
                entity.Property(e => e.Status).IsRequired().HasMaxLength(16);
                // Rows written before moves and deletes existed are all creates.
                entity.Property(e => e.Kind).IsRequired().HasMaxLength(16).HasDefaultValue(AssistantProposalKind.Create);
                entity.Property(e => e.ToolCallId).IsRequired().HasMaxLength(128);
                entity.HasOne(e => e.Conversation)
                      .WithMany()
                      .HasForeignKey(e => e.ConversationId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasIndex(e => e.ConversationId);
            });

            modelBuilder.Entity<SquadEvent>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Title).IsRequired().HasMaxLength(100);
                entity.Property(e => e.CreatedByUserId).IsRequired();
                // The calendar belongs to the squad: it goes when the squad goes, not when its
                // creator leaves.
                entity.HasOne(e => e.Squad)
                      .WithMany()
                      .HasForeignKey(e => e.SquadId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasIndex(e => new { e.SquadId, e.StartTime });
            });

            modelBuilder.Entity<SquadEventTask>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Title).IsRequired().HasMaxLength(200);
                entity.HasOne(e => e.SquadEvent)
                      .WithMany()
                      .HasForeignKey(e => e.SquadEventId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasIndex(e => e.SquadEventId);
            });

            modelBuilder.Entity<SquadEventTaskCheck>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.UserId).IsRequired();
                entity.HasOne(e => e.Task)
                      .WithMany()
                      .HasForeignKey(e => e.SquadEventTaskId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasIndex(e => new { e.SquadEventTaskId, e.UserId, e.OccurrenceDate })
                      .IsUnique()
                      .HasDatabaseName(OneTaskCheckPerMemberDayIndex);
            });

            modelBuilder.Entity<SquadEventCheckIn>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.UserId).IsRequired();
                entity.HasOne(e => e.SquadEvent)
                      .WithMany()
                      .HasForeignKey(e => e.SquadEventId)
                      .OnDelete(DeleteBehavior.Cascade);
                entity.HasIndex(e => new { e.SquadEventId, e.UserId, e.OccurrenceDate })
                      .IsUnique()
                      .HasDatabaseName(OneCheckInPerMemberDayIndex);
            });

            modelBuilder.Entity<UserAiSettings>(entity =>
            {
                entity.HasKey(e => e.UserId);
                entity.HasOne(e => e.User)
                      .WithMany()
                      .HasForeignKey(e => e.UserId)
                      .OnDelete(DeleteBehavior.Cascade);
            });
        }
    }
}
