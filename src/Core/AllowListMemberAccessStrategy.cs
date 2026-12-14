using System.Reflection;
using Fluid;

namespace PoSh.FluidTemplateEngine.Core;

/// <summary>
/// Exposes only the instance members of registered .NET types.
/// Fluid's default strategy reads any public member of any object.
/// </summary>
internal sealed class AllowListMemberAccessStrategy : DefaultMemberAccessStrategy
{
    private const BindingFlags InstanceMembers = BindingFlags.Public | BindingFlags.Instance;

    private readonly Dictionary<Type, HashSet<string>> _allowed = [];
    private readonly StringComparer _comparer;

    public AllowListMemberAccessStrategy(
        IEnumerable<(Type Type, IReadOnlyList<string>? Members)> registrations,
        bool ignoreCasing)
    {
        _comparer = ignoreCasing ? StringComparer.OrdinalIgnoreCase : StringComparer.Ordinal;

        foreach (var (type, members) in registrations)
        {
            var names = type.GetProperties(InstanceMembers)
                .Where(p => p.GetIndexParameters().Length == 0 && p.GetGetMethod() != null)
                .Select(p => p.Name)
                .Concat(type.GetFields(InstanceMembers).Select(f => f.Name))
                .ToHashSet(_comparer);

            if (members is { Count: > 0 })
            {
                names.IntersectWith(members);
            }

            _allowed[type] = names;
        }
    }

    public override MemberAccessor GetAccessor(Type type, string name, StringComparer stringComparer)
        => IsAllowed(type, name) ? base.GetAccessor(type, name, _comparer) : null!;

    private bool IsAllowed(Type type, string name)
    {
        for (var current = type; current != null && current != typeof(object); current = current.BaseType)
        {
            if (_allowed.TryGetValue(current, out var names) && names.Contains(name))
            {
                return true;
            }
        }

        return type.GetInterfaces()
            .Any(i => _allowed.TryGetValue(i, out var names) && names.Contains(name));
    }
}
