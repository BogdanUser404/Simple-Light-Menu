/*
	Simple Light Menu.
	(C) Bogdan Yachmenev 2026
	License: GNU GPL 3.0
*/

namespace SLDE {
	using Gtk;
	using GLib;
	using Gdk;

	public class SLDEMenuApp : Gtk.Application {
		public SLDEMenuApp () {
			Object (
				application_id: "org.slde.menu",
				flags: ApplicationFlags.DEFAULT_FLAGS
			);
		}

		protected override void activate () {
			var win = new Gtk.ApplicationWindow (this);
			win.set_default_size (700, 500);
			win.title = "SLDE Menu";
			win.decorated = false;

			ensure_config_exists ();
			load_styles ();
			var menu_widget = new AppMenuWidget ();
			win.set_child (menu_widget);

			win.notify["is-active"].connect (() => {
				if (!win.is_active) {
					win.close ();
				}
			});

			var key_controller = new Gtk.EventControllerKey ();
			key_controller.key_pressed.connect ((keyval, keycode, state) => {
				if (keyval == Gdk.Key.Escape) {
					win.close ();
					return true;
				}
				return false;
			});
			((Gtk.Widget) win).add_controller (key_controller);


			win.present ();
		}

		private void ensure_config_exists () {
			string path = Path.build_filename (Environment.get_user_config_dir (), "SLDE-menu");
			if (!FileUtils.test (path, FileTest.IS_DIR)) {
				DirUtils.create_with_parents (path, 0755);
			}
		}

		private void load_styles () {
			var provider = new Gtk.CssProvider ();
			string css_path = Path.build_filename (Environment.get_user_config_dir (), "SLDE-menu", "style.css");

			if (FileUtils.test (css_path, FileTest.EXISTS)) {
				try {
					var file = File.new_for_path (css_path);
					provider.load_from_file (file);
					Gtk.StyleContext.add_provider_for_display (
						Gdk.Display.get_default (),
						provider,
						Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
					);
				} catch (Error e) {
					warning ("Failed to load styles: %s", e.message);
				}
			}
		}

		public static int main (string[] args) {
			return new SLDEMenuApp ().run (args);
		}
	}
}
