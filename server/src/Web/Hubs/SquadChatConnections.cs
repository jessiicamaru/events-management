namespace HabitTracker.Web.Hubs
{
    /// <summary>
    /// Which connections joined which squad's live chat (<see cref="SocialHub.JoinSquadGroup"/>), and
    /// as whom. SignalR cannot list a group's members, so without this a member who left or was
    /// removed stayed in the group and kept receiving the chat until they reconnected.
    /// </summary>
    /// <remarks>In memory, for the one server this runs on.</remarks>
    public sealed class SquadChatConnections
    {
        private readonly object _lock = new();
        private readonly Dictionary<string, (string UserId, HashSet<Guid> Squads)> _byConnection = new();

        public void Joined(string connectionId, string userId, Guid squadId)
        {
            lock (_lock)
            {
                if (!_byConnection.TryGetValue(connectionId, out var entry))
                {
                    entry = (userId, new HashSet<Guid>());
                    _byConnection[connectionId] = entry;
                }
                entry.Squads.Add(squadId);
            }
        }

        public void Disconnected(string connectionId)
        {
            lock (_lock) _byConnection.Remove(connectionId);
        }

        /// <summary>
        /// The connections <paramref name="userId"/> has in <paramref name="squadId"/>'s chat, which
        /// are forgotten as they are returned: the caller is about to take them out of it.
        /// </summary>
        public IReadOnlyList<string> Remove(string userId, Guid squadId)
        {
            lock (_lock)
            {
                var connections = _byConnection
                    .Where(c => c.Value.UserId == userId && c.Value.Squads.Contains(squadId))
                    .Select(c => c.Key)
                    .ToList();
                foreach (var connection in connections) _byConnection[connection].Squads.Remove(squadId);
                return connections;
            }
        }
    }
}
