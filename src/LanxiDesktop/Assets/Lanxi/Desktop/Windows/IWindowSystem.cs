using System.Collections.Generic;

namespace Lanxi.Desktop.Windows
{
    public interface IWindowSystem
    {
        IReadOnlyList<WindowSnapshot> GetWindows();
    }
}
