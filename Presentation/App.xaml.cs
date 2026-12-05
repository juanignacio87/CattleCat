using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;

namespace Presentation
{
    /// <summary>
    /// Lógica de interacción para App.xaml
    /// </summary>
    public partial class App : Application
    {
#if NET10_0_OR_GREATER
        public App()
        {
            System.Data.Common.DbProviderFactories.RegisterFactory(
                "System.Data.SqlClient", System.Data.SqlClient.SqlClientFactory.Instance);
        }
#endif
    }
}
