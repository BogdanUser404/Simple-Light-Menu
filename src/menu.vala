/*
	Simple Light Menu.
	(C) Bogdan Yachmenev 2026
	License: GNU GPL 3.0
*/

namespace SLDE {
	using Gtk;
	using GLib;

	public class AppMenuWidget : Gtk.Box {
		private FlowBox grid;
		private ListBox category_list;
		private SearchEntry search_entry;
		private ScrolledWindow scroll;
		private List<AppInfo> all_apps;

		public AppMenuWidget () {
			Object (orientation: Gtk.Orientation.HORIZONTAL, spacing: 0);

			category_list = new ListBox ();
			category_list.width_request = 200;
			category_list.get_style_context ().add_class ("sidebar");
			category_list.row_selected.connect (on_category_selected);

			var cat_scroll = new ScrolledWindow (null, null);
			cat_scroll.add (category_list);
			cat_scroll.hscrollbar_policy = PolicyType.NEVER;
			cat_scroll.vexpand = true;
			cat_scroll.valign = Align.FILL;
			cat_scroll.hexpand = false;
			this.pack_start (cat_scroll, false, true, 0);

			var right_box = new Box (Orientation.VERTICAL, 10);
			right_box.hexpand = true;
			right_box.margin_top = right_box.margin_bottom = 12;
			right_box.margin_start = right_box.margin_end = 12;
			this.pack_start (right_box, true, true, 0);

			search_entry = new SearchEntry ();
			search_entry.placeholder_text = "Search apps...";
			search_entry.search_changed.connect (() => { grid.invalidate_filter (); });
			right_box.pack_start (search_entry, false, false, 0);

			scroll = new ScrolledWindow (null, null);
			scroll.vexpand = true;
			grid = new FlowBox ();
			grid.set_max_children_per_line (6);
			grid.selection_mode = SelectionMode.NONE;
			grid.row_spacing = 15;
			grid.column_spacing = 15;
			grid.set_filter_func (filter_func);
			scroll.add (grid);
			right_box.pack_start (scroll, true, true, 0);

			var power_box = new Box (Orientation.HORIZONTAL, 10);
			power_box.homogeneous = true;
			power_box.margin_top = 10;

			var shutdown_btn = create_power_button ("system-shutdown-symbolic", "Shutdown");
			shutdown_btn.clicked.connect (() => { run_systemctl ("poweroff"); });
			power_box.pack_start (shutdown_btn, true, false, 0);

			var suspend_btn = create_power_button ("system-suspend-symbolic", "Suspend");
			suspend_btn.clicked.connect (() => { run_systemctl ("suspend"); });
			power_box.pack_start (suspend_btn, true, false, 0);

			var reboot_btn = create_power_button ("system-reboot-symbolic", "Reboot");
			reboot_btn.clicked.connect (() => { run_systemctl ("reboot"); });
			power_box.pack_start (reboot_btn, true, false, 0);

			right_box.pack_start (power_box, false, false, 0);

			load_apps_and_categories ();
			this.show_all ();
		}

		private Button create_power_button (string icon_name, string tooltip) {
			var btn = new Button ();
			var img = new Image.from_icon_name (icon_name, IconSize.BUTTON);
			btn.set_image (img);
			btn.always_show_image = true;
			btn.tooltip_text = tooltip;
			btn.get_style_context ().add_class ("power-button");
			return btn;
		}

		private void run_systemctl (string action) {
			try {
				Process.spawn_command_line_async ("systemctl " + action);
			} catch (Error e) {
				stderr.printf ("Failed to run systemctl %s: %s\n", action, e.message);
			}
		}

		private void load_apps_and_categories () {
			all_apps = AppInfo.get_all ();
			stdout.printf ("[DEBUG] Total apps: %u\n", all_apps.length ());
			all_apps.sort ((a, b) => {
				return a.get_name ().down ().collate (b.get_name ().down ());
			});

			add_cat ("All applications", null);
			add_cat ("Internet", "Network");
			add_cat ("Graphics", "Graphics");
			add_cat ("Office", "Office");
			add_cat ("Games", "Game");
			add_cat ("Multimedia", "AudioVideo");
			add_cat ("System", "System");
			add_cat ("Development", "Development");
			add_cat ("Utilities", "Utility");

			var first_row = category_list.get_row_at_index (0);
			if (first_row != null) {
				category_list.select_row (first_row);
				show_category (null);
			}
		}

		private void add_cat (string name, string? filter) {
			var label = new Label (name);
			label.xalign = 0;
			label.margin_start = 15;
			label.margin_top = label.margin_bottom = 12;
			label.set_data<string> ("filter", filter);
			var row = new ListBoxRow ();
			row.add (label);
			category_list.add (row);
		}

		private void on_category_selected (ListBoxRow? row) {
			if (row == null) return;
			var label = row.get_child () as Label;
			if (label == null) return;
			string? filter = label.get_data<string> ("filter");
			show_category (filter);
		}

		private void show_category (string? filter) {
			var children = grid.get_children ();
			foreach (var child in children) {
				grid.remove (child);
			}

			int added = 0;
			foreach (var app in all_apps) {
				if (!app.should_show ()) continue;

				bool match = false;
				if (filter == null) {
					match = true;
				} else {
					var d_app = app as DesktopAppInfo;
					if (d_app != null) {
						string cats = d_app.get_categories () ?? "";
						if (cats.contains (filter)) match = true;
					}
				}

				if (match) {
					var widget = create_item (app);
					if (widget != null) {
						grid.add (widget);
						added++;
					}
				}
				grid.show_all();
			}
			stdout.printf ("[DEBUG] Category filter='%s': %d apps added to grid\n", filter ?? "(all)", added);
			scroll.get_vadjustment ().set_value (0);
		}

		private Widget? create_item (AppInfo app) {
			try {
				var btn = new Button ();
				btn.relief = ReliefStyle.NONE;
				btn.get_style_context ().add_class ("app-item");

				var box = new Box (Orientation.VERTICAL, 6);

				// Безопасное получение иконки
				var icon_theme = IconTheme.get_default ();
				var app_icon = app.get_icon ();
				Image icon;
				if (app_icon != null) {
					icon = new Image.from_gicon (app_icon, IconSize.DIALOG);
				} else {
					// fallback: иконка "application-x-executable"
					icon = new Image.from_icon_name ("application-x-executable", IconSize.DIALOG);
				}
				icon.pixel_size = 56;

				var label = new Label (app.get_name ());
				label.ellipsize = Pango.EllipsizeMode.END;
				label.max_width_chars = 12;

				box.pack_start (icon, false, false, 0);
				box.pack_start (label, false, false, 0);
				btn.add (box);
				btn.set_data<string> ("name", app.get_name ().down ());

				btn.clicked.connect (() => {
					try {
						app.launch (null, null);
					} catch (Error e) {
						stderr.printf ("Error launching app: %s\n", e.message);
					}
				});
				return btn;
			} catch (Error e) {
				stderr.printf ("[ERROR] Failed to create item for '%s': %s\n", app.get_name (), e.message);
				return null;
			}
		}

		private bool filter_func (FlowBoxChild child) {
			string text = search_entry.get_text ().down ().strip ();
			if (text == "") return true;
			var btn = child.get_child () as Button;
			if (btn == null) return false;
			string? name = btn.get_data<string> ("name");
			return (name != null) ? name.contains (text) : false;
		}
	}
}