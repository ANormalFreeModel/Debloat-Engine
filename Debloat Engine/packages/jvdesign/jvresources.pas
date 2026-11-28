unit JvResources;

{$mode objfpc}{$H+}

interface

uses

  {$IFDEF UNITVERSIONING}
  JclUnitVersioning,
  {$ENDIF UNITVERSIONING}
  JvConsts;

resourcestring
  rs_button_ok_caption = '&OK';
  rs_button_cancel_caption = 'Cancel';
  rs_back_button_caption = '< &Back';
  rs_prev_button_caption = '< &Prev';
  rs_next_button_caption = '&Next >';
  rs_date_dlg_caption = 'Select a Date';
  rs_details_left_caption = '<< &Details';
  rs_details_right_caption = '&Details >>';

  rs_undo_item = '&Undo';
  rs_cut_item = 'Cu&t';
  rs_copy_item = '&Copy';
  rs_paste_item = '&Paste';
  rs_delete_item = '&Delete';
  rs_select_all_item = 'Select &All';

  rs_empty_item = '<Empty>';
  rs_no_name = '(unnamed)';

  rs_database_name = 'Database name: %s';
  rs_data_item_render_has_no_text = '(item does not support the IJvDataItemText interface)';
  RsError = 'Error';
  rs_false = 'False';
  rs_true = 'True';

  rs_e_error_setup_dll = 'SetupApi.dll not found';
  rs_e_internal_error = 'internal error';
  rs_e_unterminated_string_nears = 'unterminated string near %s';
  rs_e_stack_overflow = 'stack overflow';
  rs_e_stack_underflow = 'stack underflow';
  rs_e_return_stack_underflow = 'return stack underflow';
  rs_e_not_implemented = 'not implemented';
  rs_e_del_sub_tree_not_implemented = 'DeleteSubTreeInt has not been implemented yet';
  rs_e_date_out_of_range = '%0:s - Enter a date between "%1:s" and "%2:s"';
  rs_e_date_out_of_min = '%0:s - Enter a date after "%1:s"';
  rs_e_date_out_of_max = '%0:s - Enter a date before "%1:s"';
  rs_eid3_no_controller = 'No controller specified';
  rs_e_return_stack_overflow = 'return stack overflow';
  rs_e_sorry_for_one_dimensional_arrays_only = 'Sorry, for one-dimensional arrays only';
  rs_e_local_database = 'Cannot perform this operation on a local database';

  rs_e_interface_not_supported = '%0:s does not support the %1:s interface';
  rs_e_circular_reference = 'Circular reference not allowed';

  rs_e_source_bitmap_too_small = 'Source bitmap too small';

resourcestring
  rs_ani_extension = 'ani';
  rs_ani_filter_name = 'ANI Image';
  rs_ani_cur_filter = 'Animated Cursors (*.ani)|*.ani|Any files (*.*)|*.*';

  rs_e_invalid_animated_icon_image = 'Invalid animated icon image';

resourcestring
  rs_e_not_supported = 'Method not supported';
  rs_e_buf_too_small_fmt = 'Buffer too small (%d bytes required)';

resourcestring
  rs_e_read_value_failed = 'TJvAppIniFileStorage.ReadValue: Section undefined';
  rs_e_write_value_failed = 'TJvAppIniFileStorage.WriteValue: Section undefined';

resourcestring
  rs_root_value_replace_fmt =
    'The Default Root Value "%0:s" has been replaced with "%1:s".' + sLineBreak +
    'Please change the value in the FileVersionInfo Project Properties.';

  rs_e_unable_to_create_key = 'Unable to create key ''%s''';
  rs_e_enumerating_registry = 'Error enumerating registry';

resourcestring
  rs_e_invalid_type = 'Invalid type';
  rs_e_unknown_base_type = 'Unknown base type for given set';
  rs_e_invalid_path = 'Invalid path';
  rs_e_not_a_unique_root_path = '''%s'' is not a unique root path';
  rs_e_circular_reference_of_storages = 'Circular reference of storages';
  rs_jv_app_storage_synchronize_timeout = '%s: Mutex Timeout';
  rs_jv_app_storage_synchronize_procedure_name = 'TJvCustomAppStorage.Synchronize:';

resourcestring
  rs_load_settings = 'Load Settings';
  rs_save_settings = 'Save Settings';
  rs_delete_settings = 'Delete Settings';
  rs_load_caption = '&Load';
  rs_save_caption = '&Save';
  rs_delete_caption = '&Delete';

  rs_e_dyn_control_engine_not_defined =
    'TJvAppStorageSelectList.CreateDialog: DynControlEngine not defined!';
  rs_e_dyn_app_storage_not_defined =
    'TJvAppStorageSelectList.GetSelectListPath: No AppStorage assigned';

resourcestring
  rs_e_node_cannot_be_empty = 'The node must be given a name';
  rs_e_path_doesnt_exists = 'Path ''%s'' does not exists';
  rs_e_not_a_boolean_value = '''%s'' is not a valid boolean value';
  rs_e_node_name_cannot_contain_spaces =
    'XML Node names cannot contain white space and the WhiteSpaceReplacement property is empty. Please set the WhiteSpaceReplacementProperty to a non empty value.';
  rs_e_white_space_replacement_cannot_contain_spaces =
    'The WhiteSpaceReplacement property cannot contain any white spaces.';
  rs_e_node_name_cannot_invalid_chars =
    'XML Node names cannot contain invalid chars ("%s") and the InvalidCharReplacement property is empty. Please set the InvalidCharReplacement to a non empty value.';
  rs_e_not_allowed_character_for_property =
    '"%0:s" is not an allowed character for the %1:s property.';

resourcestring
  rs_not_connected = 'Not connected';
  rs_error_message_prefix = 'Error #';

  rs_e_invalid_driver_index =
    '%0:d is an invalid driver index. The maximum value is %1:d' + sLineBreak +
    'This may also happen if the device could not be initialized properly.';

resourcestring
  s_chain_error =
    'Message from %0:s.%1:s:' + sLineBreak + sLineBreak +
    'Oops... Messing up %2:s''s window procedure chain.%3:s';
  s_workaround = '';

resourcestring
  rs_e_parent_required = 'Control ''%s'' has no parent window';
  rs_e_parent_given_not_a_parent = 'Parent given is not a parent of ''%s''';

resourcestring
  rs_e_out_of_range_x_float = 'Value must be between %.*f and %.*f';

resourcestring
  rs_change_password = 'Change password';
  rs_old_password_label = '&Old password:';
  rs_new_password_label = '&New password:';
  rs_confirm_password_label = '&Confirm password:';
  rs_password_changed = 'Password has been changed';
  rs_password_not_changed = 'Password has not been changed';
  rs_passwords_mismatch = 'The new and confirmed passwords do not match';

resourcestring
  rs_old_passwords_mismatch = 'The current and old passwords do not match';
  rs_change_button_caption = 'Change';
  rs_password_length_to_short = 'Password length must be greater or equal %d';
  rs_password_not_allowed_characters = 'Password contains not allowed characters';

resourcestring
  rs_do_you_want_to_change_password = 'Do you want to change the password?';

resourcestring
  rs_logon_to_database = 'Logon to Database';
  rs_btn_connect = 'Connect';
  rs_btn_additional = 'Additional';
  rs_btn_hint_add_definition_to_list = 'Add Definition to List';
  rs_btn_hint_select_definition_from_list = 'Select Definition from List';
  rs_btn_hint_delete_definition_from_list = 'Delete Definition from List';
  rs_page_by_user = 'By User';
  rs_page_by_database = 'By Database';
  rs_page_by_group = 'By Group';
  rs_page_default_list = 'Default List';
  rs_username = '&Username';
  rs_password = '&Password';
  rs_database = '&Database';
  rs_shortcut = '&Shortcut';
  rs_connect_as = 'Connect-&As';

  rs_import_connection_list = 'Import Connection List';
  rs_export_connection_list = 'Export Connection List';
  rs_connection_list_import_overwrite = 'Overwrite';
  rs_connection_list_import_append = 'Append';
  rs_connection_list_import_append_overwrite_existing_entries =
    'Append/Overwrite existing entries?';
  rs_no_connection_entries_found = 'No Connection Entries found!';
  rs_connection_list_export_import_filter =
    'XML-Files (*.xml)|*.xml|INI-Files (*.ini)|*.ini|All Files (*.*)|*.*';
  rs_connection_list_item_name = 'Connection';
  rs_group_name_undefined = 'Undefined';
  rs_checkbox_save_passwords = '&Save Passwords';
  rs_check_box_group_by_user = 'Group By User';
  rs_check_box_group_by_database = 'Group By Database';

resourcestring
  rs_oracle_home = 'Oracle Home';
  rs_use_net_option_for_direct_connect = 'Use Net-Option for direct connect';
  rs_net_option_check_box_hint =
    'If this option is activated the connecting passed sql*net'#13#10 +
    'and tries to connect to the server direct via tcpip.'#13#10 +
    'The database name must contain Server name, Oracle service name,'#13#10 +
    'and port in the following format:'#13#10 + '    Host:Port:SID'#13#10 +
    '  Where'#13#10 + '    Host is the address of server;'#13#10 +
    '    Port is the number of port that server listens to;'#13#10 +
    '    SID is system identifier that specifies Global Database Name.';
  rs_net_option_connection_list = 'NET Option';

resourcestring
  rs_db_except_caption = 'Database Engine Error';
  rs_bde_error_label = 'BDE Error';
  rs_server_error_label = 'Server Error';
  rs_error_msg_label = 'Error message';

resourcestring
  rs_e_capture_filter = 'Cannot perform this operation when controls are captured';
  rs_e_not_capture_filter = 'Cannot perform this operation when controls are not captured';

resourcestring
  rs_e_invalid_user_name = 'Invalid user name or password';
  rs_last_login_user_name = 'Last Login User';
  rs_select_database = 'SelectDatabase';
  rs_last_alias_name = 'LastAlias';

resourcestring
  rs_e_invalid_reference_descriptor = 'Invalid reference descriptor';

resourcestring
  rs_retry_login = 'Do you wish to retry the connect to database?';

  rs_e_table_not_in_exclusive_mode = 'Table must be opened in exclusive mode to add passwords';
  rs_e_table_not_open = 'Table must be opened to pack';
  rs_e_table_not_open_exclusively = 'Table must be opened exclusively to pack';
  rs_e_no_paradox_d_base_table = 'Table must be either of Paradox or dBASE type to pack';

resourcestring
  rs_e_need_behavior_label = 'Cannot call %s.Create with ALabel = nil';
  rs_e_no_owner_label_parent = 'OwnerLabel.Parent is nil in %s.Start';

resourcestring
  rs_e_gradient_deprecated =
    'Gradient is no longer available, use a TJvGradient component instead';

resourcestring
  rs_e_shell_not_compatible = 'Shell not compatible with BrowseForFolder';

resourcestring
  rs_e_owner_must_be_form = '%s owner must be a TForm';

resourcestring
  rs_calculator_caption = 'Calculator';

resourcestring
  rs_e_invalid_date_str = 'Invalid date specification to TMonthCalStrings (%s)';
  rs_e_cannot_assign = 'Cannot assign %0:s to a %1:s';
  rs_e_invalid_argument_to_set_day_states = 'Invalid argument to SetDayStates';
  rs_e_invalid_appearance =
    'TJvCustomMonthCalendar.CreateWithAppearance: cannot be created without valid Appearance';

resourcestring
  rs_e_owner_must_be_t_custom_form = 'TJvCaptionButton owner must be a TCustomForm';

resourcestring
  rs_e_invalid_caret_owner = '%s: cannot be created without a valid Owner';

resourcestring
  rs_file_name_change = 'Filename Change';
  rs_directory_name_change = 'Directory Name Change';
  rs_attributes_change = 'Attributes Change';
  rs_size_change = 'Size Change';
  rs_write_change = 'Write Change';
  rs_security_change = 'Security Change';

  rs_e_fmt_cannot_change_name = 'Cannot change %s when active';
  rs_e_fmt_invalid_path = 'Invalid or empty path (%s)';
  rs_e_fmt_max_count_exceeded = 'Maximum of %d items exceeded';
  rs_e_fmt_invalid_path_at_index = 'Invalid or empty path ("%0:s") at index %1:d';
  rs_e_notify_error_fmt = '%0:s:' + sLineBreak + '%1:s';

resourcestring
  rs_chart_designtime_label = ': JEDI JVCL Charting Component';
  rs_no_data = 'No data. (Data.ValueCount=0)';
  rs_graph_header = 'Graph Header';
  rs_current_headers = 'Current Header: %s';
  rs_x_axis_headers = 'X Axis Header: %s';
  rs_graph_scale = 'Graph Scale';
  rs_y_axis_scales = 'Y Axis Scale: %s';
  rs_no_values_here = 'No values here!';
  rs_na = ' n/a ';

  rs_e_data_index_cannot_be_negative = 'Data: index cannot be negative';
  rs_e_pen_index_invalid = 'Data: pen index invalid/out of range.';
  rs_e_data_index_too_large_probably_an_internal =
    'Data: index too large. Probably an internal error';
  rs_e_get_average_value_index_negative = 'GetAverageValue: Index negative';
  rs_e_set_average_value_index_negative = 'SetAverageValue: Index negative';
  rs_e_chart_options_pen_count_pen_count_out_of =
    'JvChart.Options.PenCount - PenCount out of range';
  rs_e_chart_options_x_start_offset_value_out_o =
    'JvChart.Options.XStartOffset  - value out of range';
  rs_e_unable_to_get_canvas = 'Unable to get canvas';

resourcestring
  rs_e_begin_unsupported_nested_call =
    'TJvCustomCheckedMaskEdit.BeginInternalChange: Unsupported nested call!';
  rs_e_end_unsupported_nested_call =
    'TJvCustomCheckedMaskEdit.EndInternalChange: Unsupported nested call!';

  rs_clipboard_unknown = 'Cannot display. Data in Clipboard is in an unknown format.';
  rs_clipboard_empty = 'Clipboard is empty';

resourcestring
  rs_e_no_render_format_event_given = 'No OnRenderFormat was given';

resourcestring
  rs_other_caption = '&Other...';

resourcestring
  rs_custom_caption = 'Custom...';
  rs_new_color_prefix = 'Custom';

resourcestring
  rs_delphi_constant_names = 'Delphi constant names';
  rs_english_names = 'English names';
  rs_custom_colors = 'Custom colors';
  rs_standard_colors = 'Standard colors';
  rs_system_colors = 'System colors';
  rs_no_settings = '(no settings)';

  rs_e_specified_mapping_error = 'Specified mapping does not belong to the current provider';
  rs_e_already_registered = '''%s'' is already registered';
  rs_e_no_icr = 'Component does not support IInterfaceComponentReference';
  rs_e_no_col_prov = 'Component does not support IJvColorProvider';
  rs_e_mapping_collection_expected = 'Mapping collection expected';
  rs_e_expected_mapping_name = 'Expected mapping name';
  rs_e_expected_name_mappings = 'Expected name mappings';
  rs_e_invalid_name_mapping_specification = 'Invalid name mapping specification';
  rs_e_unknown_color = 'Unknown color ''%s''';
  rs_e_invalid_color = 'Invalid color (%d)';
  rs_e_item_not_for_list = 'Item does not belong to this list';

resourcestring
  rs_cap_sel_all = '&Select all';
  rs_cap_desel_all = '&Deselect all';
  rs_cap_invert_all = '&Invert all';
  rs_e_no_more_length = 'Too many items selected';

resourcestring
  rs_e_read_only_property = 'This value is read-only and cannot be changed.';
  rs_file_type_string = '%s file';
  rs_attr_archive_short_string = 'A';
  rs_attr_compressed_short_string = 'C';
  rs_attr_directory_short_string = 'D';
  rs_attr_read_only_short_string = 'R';
  rs_attr_hidden_short_string = 'H';
  rs_attr_system_short_string = 'S';

resourcestring
  rs_context_item_empty_caption = '(no context assigned to this item)';
  rs_e_no_context_assigned = 'No context has been assigned to this item';

  rs_e_no_context_item = 'Specified item is not a context item';
  rs_e_not_supported_i_interface_component_reference =
    'Component does not support IInterfaceComponentReference';
  rs_e_not_supported_i_jv_data_provider = 'Component does not support IJvDataProvider';

resourcestring
  rs_idle = 'Idle';
  rs_normal = 'Normal';
  RsHigh = 'High';
  rs_real_time = 'RealTime';

  rs_e_process_is_running = 'Cannot perform this operation when process is running';
  rs_e_process_not_running = 'Process is not running';

resourcestring
  rs_replace_existing_database = 'Replace existing database?';
  rs_cvs_database = 'CSV Database';
  rs_find_text = 'Find Text:';
  rs_first_hint = 'First';
  rs_previous_hint = 'Previous';
  rs_find_hint = 'Find';
  rs_next_hint = 'Next';
  rs_last_hint = 'Last';
  rs_add_hint = 'Add';
  rs_delete_hint = 'Delete';
  rs_post_hint = 'Post';
  rs_refresh_hint = 'Refresh';
  rs_e_no_fields_defined = 'No fields defined';

resourcestring
  rs_error_row_item = '<ERROR>';
  rs_e_csv_err_format = '%0:s: %1:s';
  rs_e_csv_err_format2 = '%0:s: %1:s (%2:d)';
  rs_e_csv_invalid_separator_fmt = 'Invalid separator character (%s)';
  rs_e_problem_reading_row = 'Problem reading row %d';
  rs_e_no_record = 'No records';
  rs_e_no_field_names_match = 'No field names match in these datasets. CopyFromDataset failed.';
  rs_e_time_t_conv_error = 'SetFieldData Error - TimeT-to-DateTime conversion error';
  rs_e_field_type_not_handled = 'SetFieldData Error - Field type not handled';
  rs_e_unable_to_locate_csv_file_info = 'Unable to locate CSV file information for field %s';
  rs_e_physical_location_of_csv_field = 'Physical location of CSV field %s unknown';
  rs_e_invalid_field_type_character = 'Invalid field type character: %s';
  rs_e_csv_no_record = 'No database record';
  rs_e_unexpected_error = 'Unexpected error parsing CSV Field Definitions';
  rs_e_field_definition_error =
    'Field Definition Error. CsvFieldDef, FieldDefs, and file contents must match';
  rs_e_invalid_csv_key_def = 'Invalid CsvKeyDef property. InternalInitFieldDefs failed';
  rs_e_internal_error_parsing_csv_key_def =
    'Internal Error parsing CsvKeyDef. InternalInitFieldDefs failed';
  rs_e_contains_field =
    'CsvKeyDef contains field ''%s'' which is not defined. InternalInitFieldDefs failed';
  rs_e_insert_blocked = 'InternalAddRecord cannot Add. Insert blocked';
  rs_e_posting_has_been_blocked = 'Posting to this database has been blocked';
  rs_e_key_not_unique = '%s - Key is not unique ';
  rs_e_cannot_insert_new_row = 'Cannot insert new row. Insert blocked';
  rs_e_cannot_post = 'Cannot post. Not in dsEdit or dsInsert mode';
  rs_e_sort_failed_comma_separated =
    'Sort failed. You must give a comma separated list of field names';
  rs_e_sort_failed_field_names = 'Sort failed. Unable to parse field names. ';
  rs_e_sort_failed_invalid_field_name_in_list = 'Sort failed. Invalid field name in list: %s';
  rs_e_data_set_not_open = 'AppendRowString: DataSet is not open (active not set to true)';
  rs_e_error_processing_first_line = 'Error processing first line of CSV file';
  rs_e_field_in_file_but_not_in_definition =
    'ProcessCsvHeaderRow: Field %s found in file, but not in field definitions';
  rs_e_csv_field_location_error = 'CSV field location error: %s';
  rs_e_field_not_found = 'Field %s not found in the data file';
  rs_e_csv_string_too_long = 'CSV string is too long: %s...';
  rs_e_cannot_read_csv_file = 'Can''t read CSV file %s';
  rs_e_internal_limit =
    'JvCsvData - Internal Limit of MAXCOLUMNS (%d) reached. CSV Data has too many columns';
  rs_e_table_name_not_set = 'TableName not specified';
  rs_e_get_mode = 'Invalid option to GetMode';
  rs_e_no_table_name = 'TableName not specified';
  rs_e_table_name_required = 'LoadFromFile = True, so a TableName is required';
  rs_e_internal_compare = 'InternalCompare. Nil value detected';
  rs_e_invalid_table_name = 'TJvCustomCsvDataSet.GetFileName - TableName property is not set';

resourcestring
  rs_e_invalid_hex_literal = 'HexStrToInt: Invalid hex literal';

resourcestring
  rs_cur_extension = 'cur';
  rs_cur_description = 'Cursor files';
  RsCursor = 'Cursor';

  rs_e_cursor_load_from_stream = 'LoadFromStream not supported';
  rs_e_cursor_save_to_stream = 'SaveToStream not supported';

resourcestring
  rs_e_items_may_not_be_moved_in_the_main_tree = 'Items may not be moved in the main tree';
  rs_e_invalid_index = 'Invalid index';
  rs_e_item_can_not_be_deleted = 'Item cannot be deleted';
  rs_e_context_name_expected = 'Context name expected';
  rs_e_consumer_stack_is_empty = 'Consumer stack is empty';
  rs_e_context_stack_is_empty = 'Context stack is empty';
  rs_ea_context_with_that_name_already_exists = 'A context with that name already exists';
  rs_e_cannot_create_a_context_without_a_context =
    'Cannot create a context without a context list owner';
  rs_e_component_does_not_support_the_i_jv_data_pr =
    'Component does not support the IJvDataProvider interface';
  rs_e_component_does_not_support_the_i_interfac =
    'Component does not support the IInterfaceComponentReference interface';
  rs_e_you_must_specify_a_provider_before_settin =
    'You must specify a provider before setting the context';
  rs_e_provider_has_no_context_nameds = 'Provider has no context named "%s"';
  rs_e_provider_does_not_support_contexts = 'Provider does not support contexts';
  rs_e_the_specified_context_is_not_part_of_the_sa =
    'The specified context is not part of the same provider';
  rs_e_you_must_specify_a_provider_before_settin_ =
    'You must specify a provider before setting the item';
  rs_e_item_not_found_in_the_selected_context = 'Item not found in the selected context';
  rs_e_view_list_out_of_sync = 'ViewList out of sync';

  rs_e_provider_is_no_i_jv_data_consumer =
    'Provider property of ''%s'' does not point to a IJvDataConsumer';
  rs_e_component_is_not_data_consumer = 'Component ''%s'' is not a data consumer';
  rs_e_cannot_add_nil = 'Cannot add a nil pointer';
  rs_e_consumer_no_support_i_jv_data_consumer_client_notify =
    'Consumer does not support the ''IJvDataConsumerClientNotify'' interface';
  rs_e_notifier_no_supprt_i_jv_data_consumer =
    'Notifier does not support the ''IJvDataConsumer'' interface';

  rs_e_extensible_int_obj_duplicate_class = 'Implementation of that class already exists';
  rs_e_extensible_int_obj_collection_expected = 'Expected collection';
  rs_e_extensible_int_obj_class_name_expected = 'Missing ClassName property';
  rs_e_extensible_int_obj_invalid_class = 'Invalid class type';
  rs_e_data_provider_needs_items_impl =
    'Cannot create a data provider without an IJvDataItems implementation';

resourcestring
  rs_default_no_date_shortcut = 'Alt+Del';

  rs_e_must_have_a_date = '%s must have a date!';

resourcestring
  rs_none_caption = '(none)';

resourcestring
  rs_db_pos_dialog_caption = 'Change Current Record Position';
  rs_db_pos_current_position = 'Current Position';
  rs_db_pos_new_position = 'New Position';
  rs_db_pos_movement_type = 'Movement Type';
  rs_db_pos_absolute = 'Absolute';
  rs_db_pos_backward = 'Backward';
  rs_db_pos_forward = 'Forward';
  rs_db_pos_percental = 'Percental';
  rs_srw_post_button_caption = '&Post';
  rs_srw_cancel_button_caption = '&Cancel';
  rs_srw_close_button_caption = 'C&lose';

resourcestring
  s_modify_all_ok_button = 'Modify';
  s_modify_all_caption = 'Modify All Records';
  s_modify_all_modify_field = 'Modify Field';
  s_modify_all_only_if_null = 'Only If Null';
  s_modify_all_change_to = 'Change To';
  s_modify_all_clear_field_values = 'Clear Field Values';
  s_show_sql_statement_caption = 'Show Current SQL Statement';
  ssql_statement_clipboard_button = '&Clipboard';

resourcestring
  rs_inactive_data = 'Closed';
  rs_browse_data = 'Browse';
  rs_edit_data = 'Edit';
  rs_insert_data = 'Insert';
  rs_set_key_data = 'Search';
  rs_calc_fields_data = 'Calculate';

resourcestring
  rs_jv_db_grid_select_title = 'Select columns';

  rs_jv_db_grid_select_warning = 'At least one column must be visible!';
  rs_e_jv_db_grid_control_property_not_assigned =
    'JvDBGrid.EditControls: property Control not assigned';

resourcestring
  rs_e_jv_db_grid_bad_field_kind = 'Cannot sort a binary or special field';
  rs_e_jv_db_grid_index_property_missing = 'Cannot sort. An index property is missing';
  rs_e_jv_db_grid_index_missing = 'Cannot sort. The corresponding index is missing';
  rs_e_jv_db_grid_user_sort_not_assigned = 'Cannot sort. OnUserSort is not assigned';

resourcestring
  rs_html_export_doc_title = 'Grid to HTML Export';
  rs_export_word = 'Exporting to MS Word...';
  rs_export_excel = 'Exporting to MS Excel...';
  rs_export_html = 'Exporting to HTML...';
  rs_export_file = 'Exporting to CSV/Text...';
  rs_export_clipboard = 'Exporting to Clipboard...';
  rs_e_data_set_data_source_is_unassigned = 'Dataset or DataSource unassigned';
  rs_e_grid_is_unassigned = 'No grid assigned';

resourcestring
  rs_e_invalid_format_not_allowed = 'Invalid format: % not allowed';
  rs_e_invalid_formats_not_allowed = 'Invalid format: %s not allowed';

resourcestring

  rs_data_types =
    ';String;SmallInt;Integer;Word;Boolean;Float;Currency;BCD;Date;Time;DateTime;;;;Blob;Memo;Graphic;;;;;Cursor;';
  rs_param_editor = '%0:s%1:s%2:s Parameters';

  rs_e_invalid_param_field_type = 'Must have a valid field type selected';

resourcestring
  rs_key_login_section = 'Remote Login';
  rs_key_last_login_user_name = 'Last User';

resourcestring
  rs_delete_node = 'Delete %s ?';
  rs_delete_node2 = 'Delete %s (with all children) ?';
  rs_master_field_error = '"MasterField" must be integer type';
  rs_detail_field_error = '"DetailField" must be integer type';
  rs_item_field_error = '"ItemField" must be string, date or integer type';
  rs_icon_field_error = '"IconField" must be integer type';
  rs_master_field_empty = '"MasterField" property must be filled';
  rs_detail_field_empty = '"DetailField" property must be filled';
  rs_item_field_empty = '"ItemField" property must be filled';

  rs_e_move_to_mode_error = 'Invalid move mode for JvDBTreeNode';
  rs_master_detail_field_error = '"MasterField" and "DetailField" must be of same type';
  rs_e_data_set_not_active = 'DataSet not active';
  rs_e_error_value_for_detail_value = 'error value for DetailValue';

resourcestring
  rs_confirm_save = 'The data has changed. Save it?';

resourcestring
  rs_e_error_command_start = 'Invalid command start format';
  rs_e_error_command_format = 'Invalid command format: %s';

resourcestring
  rs_e_design_cannot_select = 'Cannot add a nil selection.';
  rs_e_oldest_fmt = '%0:s: Oldest ancestor of Container must be a form.';

resourcestring
  rs_e_design_nil_fmt = '%0:s: %1:s is nil';

resourcestring
  rs_close = 'Close';

resourcestring
  rs_image_must_be_square = 'image must be square for Spirographs';
  rs_sum_of_radi_tolarge = 'sum of radi too large';
  rs_both_radi_must_be_gr = 'both radi must be >%d';

resourcestring
  rs_et_jv_custom_drop_down_form_create_owner_mus =
    'TJvCustomDropDownForm.Create: Owner must be a TCustomEdit';

resourcestring
  rs_in_the_current_queue = 'in the current queue';

  rs_ds_actk_show_text = 'Do not show this dialog again';
  rs_ds_actk_ask_text = 'Do not ask me again';
  rs_ds_actk_warn_text = 'Do not warn me again';

  rs_cntdown_text = 'This dialog is closing in %s.';

  rs_cntdown_min_text = 'minute';
  rs_cntdown_mins_text = 'minutes';
  rs_cntdown_sec_text = 'second';
  rs_cntdown_secs_text = 'seconds';

  rs_e_cannot_end_custom_read_if_not_in_custom_rea =
    'Cannot end custom read if not in custom read mode';
  rs_e_cannot_end_custom_write_if_not_in_custom_wr =
    'Cannot end custom write if not in custom write mode';
  rs_e_cannot_end_read_if_not_in_read_mode = 'Cannot end read if not in read mode';
  rs_e_cannot_end_write_if_not_in_write_mode = 'Cannot end write if not in write mode';
  rs_e_jv_dsa_dialog_patch_error_jv_dsa_dialog_com =
    'JvDSADialog patch error: JvDSADialog component not found';

  rs_edsa_reg_key_create_error = 'Unable to create key %s';
  rs_edsa_duplicate_id = 'DSA dialog with ID ''%d'' is already assigned to another dialog name';
  rs_edsa_duplicate_name = 'DSA dialog named ''%s'' is already assigned to another dialog ID';
  rs_edsa_dialog_id_not_found = 'DSA dialog %d does not exist';
  rs_edsa_duplicate_ctk_id = 'CheckMarkText ID %d already registered';
  rs_edsa_dialog_id_not_stored = 'DSA dialog %d has not been stored';
  rs_edsa_key_not_found = 'Key %s does not exist';
  rs_edsa_key_no_access_as = 'Key %0:s cannot be accessed as %1:s';

  rs_e_ctrl_has_no_checked_prop = 'The specified control has no "Checked" property';
  rs_e_ctrl_has_no_caption_prop = 'The specified control has no "Caption" property';
  rs_e_dialog_id_change_only_in_design = 'The dialog ID can only be changed at design time';
  rs_e_only_allowed_on_forms = 'TJvDSADialog is only allowed on forms';
  rs_e_already_dsa_dialog = 'The form already has a TJvDSADialog component';

  rs_edsa_access_bool = 'Boolean';
  rs_edsa_access_float = 'Float';
  rs_edsa_access_int64 = 'Int64';
  rs_edsa_access_int = 'Integer';
  rs_edsa_access_string = 'string';

resourcestring
  rs_dual_list_src_caption = '&Source';
  rs_dual_list_dest_caption = '&Destination';

resourcestring
  rs_e_intf_cast_error = 'component does not support interface';
  rs_e_unsupported_control_class =
    'TJvDynControlEngine.RegisterControl: Unsupported ControlClass "%s"';
  rs_e_no_registered_control_class =
    'TJvDynControlEngine.CreateControl: No Registered ControlClass "%s"';
  rs_e_no_focus_control =
    'TJvDynControlEngine.CreateLabelControlPanel: AFocusControl must be assigned';

resourcestring
  rs_e_unassigned_field = 'TJvDynControlEngineDB.GetFieldControlType: AField must be assigned';
  rs_e_unassigned_multiple =
    'TJvDynControlEngineDB.CreateControlsFromDatasourceOnControl: ADataSource, ADataSource.Dataset and AControl must be assigned';
  rs_e_unassigned_data_set =
    'TJvDynControlEngineDB.CreateControlsFromDatasourceOnControl: ADataSource.Dataset must be active';

resourcestring
  rs_e_no_profile_datasets = 'Not all profile datasets have been assigned.';

resourcestring
  rs_e_redo_not_yet_implemented = 'Redo not yet implemented';
  rs_e_invalid_completion_mode = 'Invalid JvEditor Completion Mode';

resourcestring
  rs_e_form_link_single_instance_only = 'You only need one form link per form.';
  rs_e_link_circular_ref = 'Circular references not allowed.';

resourcestring
  rs_e_control_not_found_in_get_error = 'Control not found in GetError';
  rs_e_control_not_found_in_get_image_alignment = 'Control not found in GetImageAlignment';
  rs_e_control_not_found_in_get_image_padding = 'Control not found in GetImagePadding';
  rs_e_unable_to_add_control_in_set_error = 'Unable to add control in SetError';
  rs_e_unable_to_add_control_in_set_image_alignme = 'Unable to add control in SetImageAlignment';
  rs_e_unable_to_add_control_in_set_image_padding = 'Unable to add control in SetImagePadding';

resourcestring
  rs_code_error = '%0:s.' + sLineBreak + 'Error Code: %1:.8x (%1:d).';
  rs_module_error = 'Exception in module %0:s.' + sLineBreak + '%1:s';

resourcestring
  rs_not_found = 'Search string ''%s'' not found';
  rs_x_occurences_replaced = '%0:d occurence(s) of ''%1:s'' were replaced';
  rs_replace_caption = 'Replace';
  rs_find_caption = 'Find';

  rs_e_no_edit_assigned = 'No edit control assigned!';

resourcestring
  rs_et_jv_footer_btn_can_only_be_placed_on_at_jv_fo =
    'TJvFooterBtn can only be placed on a TJvFooter';

resourcestring
  rs_e_invalid_numbers = 'invalid number %s';
  rs_e_unrecognized_data_type_in_set_operation = 'unrecognized data type in set operation';
  rs_e_unterminated_block_near = 'unterminated block near ';
  rs_e_parser_timed_out_afterd_seconds_you_may_ha =
    'parser timed out after %d seconds; you may have circular includes';
  rs_e_unterminated_include_nears = 'unterminated include near %s';
  rs_e_illegal_space_character_in_the_include_fi =
    'illegal space character in the include file: %s';
  rs_e_can_not_find_include_files = 'Can not find include file: %s';
  rs_e_on_include_handler_not_assigned_can_not_ha =
    'OnInclude handler not assigned, can not handle include file: %s';
  rs_e_missing_comment_terminator_nears = 'missing "}" comment terminator near %s';
  rs_e_missing_xml_method_specifier_nears = 'missing XML method specifier near %s';
  rs_e_missing_data_source_method_specifier_nea = 'missing data source method specifier near %s';
  rs_e_missing_system_method_specifier_nears = 'missing system method specifier near %s';
  rs_e_missing_external_variable_method_specif =
    'missing external variable method specifier near %s';
  rs_e_missing_internal_variable_method_specif =
    'missing internal variable method specifier near %s';
  rs_e_undefined_words_nears = 'undefined word "%0:s" near %1:s';
  rs_e_script_timed_out_afterd_seconds = 'Script timed out after %d seconds';
  rs_e_can_not_assign_variables = 'can not assign variable %s';
  rs_e_variables_not_defined = 'Variable %s not defined';
  rs_e_procedures_not_defined = 'procedure %s not defined';
  rs_e_variables_not_defined_ = 'variable %s not defined';
  rs_e_systems_not_defined = 'System %s not defined';
  rs_e_can_not_assign_systems = 'can not assign System %s';
  rs_e_unrecognized_external_variable_methodss = 'unrecognized external variable method %0:s.%1:s';
  rs_e_unrecognized_internal_variable_methodss = 'unrecognized internal variable method %0:s.%1:s';
  rs_e_unrecognized_system_methodss = 'unrecognized system method %0:s.%1:s';
  rs_e_files_does_not_exist = 'File %s does not exist';
  rs_e_can_not_save_to_files = 'Can not save to file %s';
  rs_exml_selection_is_empty = 'XML selection is empty';
  rs_e_no_xml_selection_selected = 'no XML selection selected';
  rs_exml_selection_out_of_range = 'XML selection out of range';
  rs_e_invalid_xml_method_specifiers = 'invalid XML method specifier %s';
  rs_e_increment_index_expected_ins = 'Increment Index: "[" expected in %s';
  rs_e_increment_index_expected_ins_ = 'Increment Index: "]" expected in %s';
  rs_e_increment_index_expected_integer_betwee =
    'Increment Index: expected integer between "[..]" in %s';
  rs_edso_index_out_of_ranged = 'DSO index out of range %d';
  rs_edso_unknown_keys = 'DSO unknown key %s';

resourcestring
  rs_color_hint_fmt1 = 'FullColor: %0:.8x' + sLineBreak + 'ColorSpace: %1:s (%2:d)' +
    sLineBreak + 'Name: %3:s' + sLineBreak + 'Pretty name: %4:s';
  rs_color_hint_fmt2 = 'FullColor: %0:.8x, ColorSpace: %1:s (%2:d)' + sLineBreak +
    'Axis %3:s = %4:d' + sLineBreak + 'Axis %5:s = %6:d' + sLineBreak + 'Axis %7:s = %8:d';

  rs_e_duplicate_track_bar = 'TrackBar already used by component "%s"';
  rs_e_unsupported_color_space = 'Unsupported color space "%d"';

resourcestring
  rs_expanded_caption = '<< &Hide';
  rs_collapsed_caption = '&Panels >>';

resourcestring
  rs_e_no_type_info = 'The class %s contains no run time type info' +
    sLineBreak + '"Class in module" test cannot be executed';
  rs_e_unnamed_axis = 'Unnamed Color Axis';
  rs_e_unnamed_space = 'Unnamed Color Space';
  rs_eucs = 'UCS';
  rs_e_no_name = 'No Name';
  rs_ecs_not_found = 'Color Space not found: %d';
  rs_e_illegal_id = 'Color Space ID %d is illegal';
  rs_ecs_already_exists = 'Color Space Already exists [ID: %0:d, Name: %1:s]';
  rs_e_inconvertible_color = 'TColor value $%.8X cannot be converted to TJvFullColor';

  rs_rgb_red = 'Red';
  rs_rgb_green = 'Green';
  rs_rgb_blue = 'Blue';
  rs_rgb_full_name = 'True Color';
  rs_rgb_short_name = 'RGB';

  rs_hls_hue = 'Hue';
  rs_hls_lightness = 'Lightness';
  rs_hls_saturation = 'Saturation';
  rs_hls_full_name = 'Chromatic Vision';
  rs_hls_short_name = 'HLS';

  rs_cmy_cyan = 'Cyan';
  rs_cmy_magenta = 'Magenta';
  rs_cmy_yellow = 'Yellow';
  rs_cmy_full_name = 'Substractive Vision';
  rs_cmy_short_name = 'CMY';

  rs_yuv_y = 'Y Value';
  rs_yuv_u = 'U Value';
  rs_yuv_v = 'V Value';
  rs_yuv_full_name = 'PC Video';
  rs_yuv_short_name = 'YUV';

  rs_hsv_hue = 'Hue';
  rs_hsv_saturation = 'Saturation';
  rs_hsv_value = 'Value';
  rs_hsv_full_name = 'Rotation Vision';
  rs_hsv_short_name = 'HSV';

  rs_yiq_y = 'Y';
  rs_yiq_i = 'I';
  rs_yiq_q = 'Q';
  rs_yiq_full_name = 'NTSC US television standard';
  rs_yiq_short_name = 'YIQ';

  rs_ycc_y = 'Y';
  rs_ycc_cr = 'Cr';
  rs_ycc_cb = 'Cb';
  rs_ycc_full_name = 'YCrCb';
  rs_ycc_short_name = 'YCC';

  rs_xyz_x = 'X';
  rs_xyz_y = 'Y';
  rs_xyz_z = 'Z';
  rs_xyz_full_name = 'CIE XYZ';
  rs_xyz_short_name = 'XYZ';

  rs_lab_l = 'L';
  rs_lab_a = 'A';
  rs_lab_b = 'B';
  rs_lab_full_name = 'CIE LAB';
  rs_lab_short_name = 'LAB';

  rs_def_full_name = 'Delphi predefined colors';
  rs_def_short_name = 'DEF';

resourcestring
  rs_e_only_one_instance_of_t_jvg3d_local_colors =
    'Cannot create more than one instance of TJvg3DLocalColors component';

resourcestring
  rs_red_format = 'R : %3D';
  rs_green_format = 'G : %3D';
  rs_blue_format = 'B : %3D';

  rs_hint1 = 'Background Color';
  rs_hint2 = 'Foreground Color';
  rs_x_caption = 'X';
  rs_label_hint = 'Exchange colors';

  rs_default_b = 'B : ---';
  rs_default_g = 'G : ---';
  rs_default_r = 'R : ---';

resourcestring
  rs_yes = 'yes';
  rs_no = 'no';

resourcestring
  rs_e_error_during_access_glyphs_list_or_glyph_p =
    'Error during access GlyphsList or Glyph property';

resourcestring
  rs_e_only_one_instance_of_t_jvg_caption =
    'Cannot create more than one instance of TJvgCaption component';

resourcestring
  rs_no_newer_version_of_program_available = 'No newer version of program available';

resourcestring
  rs_e_no_test = 'TJvGenetic: OnTestMember must be assigned';

resourcestring
  rs_e_data_set_is_unassigned = 'DataSet is unassigned';
  rs_e_save_to_file_name_property_is_empty = 'SaveToFileName property is empty';
  rs_e_excel_not_available = 'Excel not available';

resourcestring
  RsHelp = ' help ';
  rs_open_context_menu_to_load_rtf_text_control =
    'Open context menu to load RTF text. Control shows text at runtime only.';

resourcestring
  rs_e_only_one_instance_of_t_jvg_hint =
    'Cannot create more than one instance of TJvgHint component';

resourcestring
  rs_e_unknown_url_property_version_data_url_is = 'Unknown URL: property VersionDataURL is empty';

resourcestring
  rs_gif_image = 'CompuServe GIF Image';

  rs_e_change_gif_size = 'Cannot change the Size of a GIF image';
  rs_e_no_gif_data = 'No GIF Data to write';
  rs_e_unrecognized_gif_ext = 'Unrecognized extension block: %.2x';
  rs_e_wrong_gif_colors = 'Wrong number of colors; must be a power of 2';
  rs_e_bad_gif_code_size = 'GIF code size not in range 2 to 9';
  rs_egif_decode_error = 'GIF encoded data is corrupt';
  rs_egif_encode_error = 'GIF image encoding error';
  rs_egif_version = 'Unknown GIF version';

resourcestring
  rs_equal_to = 'equal to';
  rs_starting_with = 'starting with';
  rs_ends_with = 'ends with';
  rs_contains = 'contains';
  rs_is_contained_within = 'is contained within';
  rs_not_empty = 'not empty';
  rs_step = 'Step ';
  rs_comments = 'Comments';

resourcestring
  rs_jv_mail_slot_server_error_creating_chan = 'Mailslot-Server: Error creating channel!';
  rs_jv_mail_slot_server_error_gathering_inf = 'Mailslot-Server: Error gathering information!';
  rs_jv_mail_slot_server_error_reading_messa = 'Mailslot-Server: Error reading message!';

resourcestring
  rs_progress_caption = 'Progress...[%d%%]';

resourcestring
  rs_page_of_pages = 'Page %0:d of %1:d';

resourcestring
  rs_your_text_here_caption = 'Put your text here ...';

resourcestring
  rs_ole_linked_object_not_found = 'OLE: Linked object not found.';
  rs_error_text = 'Error';
  rs_error_reading_component = 'Error reading component';

resourcestring
  rs_ofd = 'of %d';
  rs_paged = 'Page %d';
  rs_no_printer_is_installed = 'No Printer is installed';

resourcestring
  rs_print_options_page_footer = 'date|time|page';
  rs_print_options_date_format = 'd-mmm-yyyy';
  rs_print_options_time_format = 'h:nn am/pm';

resourcestring
  rs_one_instance_of_this_program_is_already_ru =
    'One instance of this program is already running. A second instance launch is not allowed.';
  rs_second_instance_launch_ofs = 'Second instance launch of %s';

resourcestring
  rs_t_jvg_small_fonts_defense_cannot_be_used_wi =
    'TJvgSmallFontsDefense cannot be used with large fonts.';

resourcestring
  rs_e_right_brackets_not_found = 'Right brackets not found';
  rs_e_right_bracket_havnt_a_left_one_posd = 'Right bracket does not have a left one. Pos: %d';
  rs_e_divide_by = 'Divide by 0';
  rs_e_duplicate_signs_at_pos = 'Duplicate signs at Pos: %d';
  rs_e_expression_string_is_empty = 'Expression string is empty';
  {$IFDEF glDEBUG}
  rs_e_object_memory_leak = 'object memory leak';
  {$ENDIF glDEBUG}

resourcestring
  rs_open_xml_tag_not_found = 'Open tag not found: <%s>';
  rs_close_xml_tag_not_found = 'Close tag not found: </%s>';
  rs_unknown_property = 'Unknown property: %s';

resourcestring
  rs_unknown_locale_id_fmt = 'Unknown Locale ID $%.4x';
  rs_hidp_status_null = 'Device not plugged in';
  rs_hidp_status_invalid_preparsed_data = 'Invalid preparsed data';
  rs_hidp_status_invalid_report_type = 'Invalid report type';
  rs_hidp_status_invalid_report_length = 'Invalid report length';
  rs_hidp_status_usage_not_found = 'Usage not found';
  rs_hidp_status_value_out_of_range = 'Value out of range';
  rs_hidp_status_bad_log_phy_values = 'Bad logical or physical values';
  rs_hidp_status_buffer_too_small = 'Buffer too small';
  rs_hidp_status_internal_error = 'Internal error';
  rs_hidp_status_i8042_trans_unknown = '8042 key translation impossible';
  rs_hidp_status_incompatible_report_id = 'Incompatible report ID';
  rs_hidp_status_not_value_array = 'Not a value array';
  rs_hidp_status_is_value_array = 'Is a value array';
  rs_hidp_status_data_index_not_found = 'Data index not found';
  rs_hidp_status_data_index_out_of_range = 'Data index out of range';
  rs_hidp_status_button_not_pressed = 'Button not pressed';
  rs_hidp_status_report_does_not_exist = 'Report does not exist';
  rs_hidp_status_not_implemented = 'Not implemented';
  rs_unknown_hid_fmt = 'Unknown HID error %x';
  rs_hid_error_prefix = 'HID Error: ';

  rs_e_direct_thread_creation_not_allowed =
    'Direct creation of a TJvDeviceReadThread object is not allowed';
  rs_e_direct_hid_device_creation_not_allowed =
    'Direct creation of a TJvHidDevice object is not allowed';
  rs_e_device_cannot_be_identified = 'Device cannot be identified';
  rs_e_device_cannot_be_opened = 'Device cannot be opened';
  rs_e_only_one_controller_per_program = 'Only one TJvHidDeviceController allowed per program';
  rs_ehid_boolean_error = 'HID Error: a boolean function failed';

resourcestring
  rs_hint_caption = 'Hint';

resourcestring
  rs_hl_ed_prop_dlg_caption = 'Editor Properties';
  rs_hl_ed_prop_dlg_ts_editor = 'Editor';
  rs_hl_ed_prop_dlg_ts_colors = 'Colors';
  rs_hl_ed_prop_dlg_lbl_editor_speed_settings = 'Editor SpeedSettings';
  rs_hl_ed_prop_dlg_cb_keyboard_layout_default = 'Default keymapping';
  rs_hl_ed_prop_dlg_gb_editor = 'Editor options:';
  rs_hl_ed_prop_dlg_cb_auto_indent = '&Auto indent mode';
  rs_hl_ed_prop_dlg_cb_smart_tab = 'S&mart tab';
  rs_hl_ed_prop_dlg_cb_backspace_unindents = 'Backspace &unindents';
  rs_hl_ed_prop_dlg_cb_group_undo = '&Group undo';
  rs_hl_ed_prop_dlg_cb_cursor_beyond_eof = 'Cursor beyond &EOF';
  rs_hl_ed_prop_dlg_cb_cursor_beyond_eol = 'Cursor beyond end of &line';
  rs_hl_ed_prop_dlg_cb_undo_after_save = '&Undo after sa&ve';
  rs_hl_ed_prop_dlg_cb_keep_trailing_blanks = '&Keep trailing blanks';
  rs_hl_ed_prop_dlg_cb_double_click_line = '&Double click line';
  rs_hl_ed_prop_dlg_cb_sytax_highlighting = 'Use &syntax highlight';
  rs_hl_ed_prop_dlg_lbl_tab_stops = '&Tab stops:';
  rs_hl_ed_prop_dlg_lbl_color_speed_settings_for = 'Color SpeedSettings for';
  rs_hl_ed_prop_dlg_lbl_element = '&Element:';
  rs_hl_ed_prop_dlg_lbl_color = '&Color:';
  rs_hl_ed_prop_dlg_gb_text_attributes = 'Text attributes:';
  rs_hl_ed_prop_dlg_gb_use_defaults_for = 'Use defaults for:';
  rs_hl_ed_prop_dlg_cb_bold = '&Bold';
  rs_hl_ed_prop_dlg_cb_italic = '&Italic';
  rs_hl_ed_prop_dlg_cb_underline = '&Underline';
  rs_hl_ed_prop_dlg_cb_def_foreground = '&Foreground';
  rs_hl_ed_prop_dlg_cb_def_background = '&Background';
  rs_hl_ed_prop_dlg_option_cant_be_changed = 'This option cannot be changed. Sorry.';

  rs_ehl_ed_prop_dlg_rahl_editor_not_assigned = 'JvHLEditor property is not assigned';
  rs_ehl_ed_prop_dlg_reg_auto_not_assigned = 'RegAuto property is not assigned';
  rs_ehl_ed_prop_dlg_grid_cell_not_found = 'Grid cell not found';

resourcestring
  rs_agent = 'TJvHTTPGrabber Delphi Component';

resourcestring
  rs_e_not_active = 'Not active';

resourcestring
  rs_e_name_msg_format = '%0:s: %1:s';
  rs_e_allowed_encodings_is_empty = 'FAllowedEncodings is empty';
  rs_e_already_reading_writing = 'Already reading or writing';
  rs_e_already_reading_writing_frame = 'Already reading/writing frame';
  rs_e_already_using_temp_stream = 'Already using temp stream';
  rs_e_cannot_call_can_read = 'Cannot call CanRead while writing';
  rs_e_controller_does_not_support_compression = 'Controller does not support compression';
  rs_e_controller_does_not_support_crc = 'Controller does not support CRC';
  rs_e_controller_does_not_support_encryption = 'Controller does not support encryption';
  rs_e_controller_does_not_support_footer = 'Controller does not support footer';
  rs_e_could_not_find_allowable_encoding = 'Could not find allowable encoding';
  rs_e_could_not_read_data = 'Could not read data from stream';
  rs_e_error_in_frame = 'Error in frame %0:s (%1:s), %2:s';
  rs_e_frame_size_differs = 'Frame size differs from actually amount of data written';
  rs_e_frame_size_too_big = 'Frame size is too big';
  rs_e_language_not_of_length3 = 'Language is not of length 3';
  rs_e_no_temp_stream = 'No temp stream';
  rs_e_not_reading_frame = 'Not reading frame';
  rs_e_not_using_temp_stream = 'Not using temp stream';
  rs_e_not_writing = 'Not writing';
  rs_e_not_writing_frame = 'Not writing frame';
  rs_e_tag_too_big = 'Tag is too big';
  rs_e_value_too_big = 'Cannot write value in v2.2; too big';
  rs_e_not_reading = 'Not reading';

  rs_eid3_frame_not_found = 'Frame not found';
  rs_eid3_unknown_encoding = 'Unknown encoding';
  rs_eid3_unknown_version = 'Unknown version';
  rs_eid3_duplicate_frame = 'Frame is a duplicate of another frame in the tag';
  rs_eid3_already_contains_frame = 'Tag already contains a ''%s'' frame';
  rs_eid3_controller_not_active = 'Controller is not active';
  rs_eid3_encoding_not_supported = 'Encoding not supported in this version';
  rs_eid3_version_not_supported = 'Version not supported';
  rs_eid3_invalid_language_value = '''%s'' is an invalid language value';
  rs_eid3_invalid_part_in_set_value = '''%s'' is an invalid ''part in set'' value';
  rs_eid3_invalid_time_value = '''%s'' is an invalid time value.' + sLineBreak +
    'Value must be of format ''HHMM''';
  rs_eid3_invalid_date_value = '''%s'' is an invalid date value.' + sLineBreak +
    'Value must be of format ''DDMM''';
  rs_eid3_value_too_big = '''%d'' is an invalid value. Value is too big';
  rs_eid3_string_too_long = '''%s'' is an invalid value. String is too long';
  rs_eid3_invalid_charin_list = 'Invalid char ''%0:s'' in string ''%1:s'' in list';
  rs_eid3_invalid_frame_class =
    'Frame class ''%0:s'' cannot be used to represent frame ID ''%1:s''';
  rs_eid3_frame_id_not_supported = 'Frame ID ''%s'' not supported by this frame';
  rs_eid3_frame_id_str_not_supported = 'Frame ID string ''%s'' not supported by this frame';

resourcestring
  rs_e_frame_id_size_can_only_be34 = 'Frame ID size can only be 3 or 4';

resourcestring
  rs_image_title = 'Image Viewer';

resourcestring
  rs_resource = 'Resource %s';
  rs_mapped_resource = 'Mapped Resource %s';
  rs_bitmap = 'Bitmap %s';
  rs_e_wrong_image_list_mode = 'Wrong image list mode. For this function the mode must be %s';

resourcestring
  rs_e_images_not_assigned = 'Images not Assigned!';

resourcestring
  rs_jv_insp_item_value_exception = 'Exception ';
  rs_jv_insp_item_un_initialized = '(uninitialized)';
  rs_jv_insp_item_unassigned = '(unassigned)';
  rs_jv_insp_item_no_value = '(no value)';

  rs_string_list_editor_caption = 'String list editor';
  rs_x_lines_caption = ' lines';
  rs_one_line_caption = '1 line';

  rs_e_jv_insp_item_has_parent = 'Item already assigned to another parent';
  rs_e_jv_insp_item_not_a_child = 'Specified Item is not a child of this item';
  rs_e_jv_insp_item_col_not_found = 'Specified column does not belong to this compound item';
  rs_e_jv_insp_item_item_is_not_col = 'Specified item is not a column of this compound item';
  rs_e_jv_insp_item_invalid_prop_value = 'Invalid property value %s';
  rs_e_jv_insp_data_no_access_as = 'Data cannot be accessed as %s';
  rs_e_jv_insp_data_not_init = 'Data not initialized';
  rs_e_jv_insp_data_not_assigned = 'Data not assigned';
  rs_e_jv_insp_data_no_value = 'Data has no value';
  rs_e_jv_insp_data_str_too_long = 'String too long';
  rs_e_jv_insp_reg_no_compare = 'Cannot compare %0:s to %1:s';
  rs_e_jv_insp_no_gen_reg = 'Unable to create generic item registration list';
  rs_e_jv_insp_paint_not_active = 'Painter is not the active painter of the specified inspector';
  rs_e_jv_insp_paint_only_used_once = 'Inspector painter can only be linked to one inspector';

  rs_e_inspector_internal_error =
    'Internal error: two data instances pointing to the same data are registered';
  rs_e_specifier_before_separator = 'A specifier should be placed before and after a separator';
  rs_ed_or_dd_only_once = '''d'' or ''dd'' should appear only once';
  rs_em_or_mm_only_once = '''m'' or ''mm'' should appear only once';
  rs_eyy_or_yyyy_only_once = '''yy'' or ''yyyy'' should appear only once';
  rs_e_only_d_or_dd_allowed = 'Only ''d'' or ''dd'' are allowed';
  rs_e_only_m_or_mm_allowed = 'Only ''m'' or ''mm'' are allowed';
  rs_e_only_yy_or_yyyy_allowed = 'Only ''yy'' or ''yyyy'' are allowed';
  rs_e_only_two_separators = 'Only two separators are allowed';
  rs_e_only_dmys_allowed = 'Only ''d'', ''m'', ''y'' and ''%s'' are allowed';
  rs_ed_or_dd_required = '''d'' or ''dd'' are required';
  rs_em_or_mm_required = '''m'' or ''mm'' are required';
  rs_eyy_or_yyyy_required = '''yy'' or ''yyyy'' are required';
  rs_e_instance_already_exists = 'Instance already exists with another name';
  rs_e_name_already_exists_for_instance = 'Name already exists for another instance';
  rs_e_instance_nonexistent = 'Instance does not exist';
  rs_e_method_already_exists = 'Method already exists with another name';
  rs_e_name_already_exists_for_method = 'Name already exists for another method';
  rs_e_named_instance_nonexistent = 'Instance named ''%s'' does not exist';
  rs_e_method_nonexistent = 'Method does not exist';
  rs_e_named_method_nonexistent = 'Method named ''%s'' does not exist';
  rs_e_not_separately = '%s cannot be created separately';
  rs_e_no_new_instance = '%s does not allow a new instance to be created';

  rs_e_jv_assert_set_top_index = 'TJvCustomInspector.SetTopIndex: unexpected MaxIdx <= -1';
  rs_e_jv_assert_inspector_painter =
    'TJvInspectorCustomCompoundItem.DivideRect: unexpected Inspector.Painter = nil';
  rs_e_jv_assert_data_parent = 'TJvInspectorSetMemberData.New: unexpected ADataParent = nil';
  rs_e_jv_assert_parent = 'TJvInspectorSetMemberData.New: unexpected AParent = nil';
  rs_e_jv_assert_prop_info = 'TJvInspectorPropData.New: unexpected PropInfo = nil';
  rs_e_jv_assert_class_info = 'TJvInspectorPropData.New: unexpected ClassInfo = nil';
  rs_e_jv_assert_ini_file = 'TJvInspectorINIFileData.New: unexpected AINIFile = nil';

resourcestring
  rs_e_no_node_specified = 'TJvInspectorxNodeData.New: No node specified';

resourcestring
  rs_e_list_out_of_bounds = 'List index out of bounds (%d)';

resourcestring
  rs_not_implemented = 'Function not yet implemented';
  rs_ole_automation_call = 'Ole automation call';

  rs_e_sorry_dynamic_arrays_support_is_made_for_o =
    'Sorry. Dynamic arrays support is made for one-dimensional arrays only';
  rs_e_unknown_record_type = 'Unknown RecordType';
  rs_e_range_check_error = 'Range check error';
  rs_array_to_array_assignment = 'Array to array assignment';

resourcestring
  rs_e_no_quick_report_found = 'TQuickRep component not found on the form';

resourcestring
  rs_e_size_must_be_even = 'The size of bounds array must be even!';

resourcestring
  rs_e_interpreter0 = 'Ok';
  rs_e_interpreter1 = 'Unknown error';
  rs_e_interpreter2 = 'Internal interpreter error: %s';
  rs_e_interpreter3 = 'User break';
  rs_e_interpreter4 = 'Re-raising an exception only allowed in exception handler';
  rs_e_interpreter5 = 'Error in unit ''%0:s'' on line %1:d : %2:s';
  rs_e_interpreter6 = 'External error in unit ''%0:s'' on line %1:d : %2:s';
  rs_e_interpreter7 = 'Access denied to ''%s''';
  rs_e_interpreter8 = 'Expression is too complex - overflow';
  rs_e_interpreter31 = 'Record ''%s'' not defined';

  rs_e_interpreter52 = 'Stack overflow';
  rs_e_interpreter53 = 'Type mismatch';
  rs_e_interpreter55 = 'Function ''main'' undefined';
  rs_e_interpreter56 = 'Unit ''%s'' not found';
  rs_e_interpreter57 = 'Event ''%s'' not registered';
  rs_e_interpreter58 = 'DFM ''%s'' not found';

  rs_e_interpreter101 = 'Error in remark';
  rs_e_interpreter103 = '%0:s expected but %1:s found';
  rs_e_interpreter104 = 'Undeclared Identifier ''%s''';
  rs_e_interpreter105 = 'Type of expression must be boolean';
  rs_e_interpreter106 = 'Class type required';
  rs_e_interpreter107 = ' not allowed before else';
  rs_e_interpreter108 = 'Type of expression must be integer';
  rs_e_interpreter109 = 'Record, object or class type required';
  rs_e_interpreter110 = 'Missing operator or semicolon';
  rs_e_interpreter111 = 'Identifier redeclared: ''%s''';

  rs_e_interpreter171 = 'Array index out of bounds';
  rs_e_interpreter172 = 'Too many array bounds';
  rs_e_interpreter173 = 'Not enough array bounds';
  rs_e_interpreter174 = 'Invalid array dimension';
  rs_e_interpreter175 = 'Invalid array range';
  rs_e_interpreter176 = 'Array type required';

  rs_e_interpreter181 = 'Too many actual parameters';
  rs_e_interpreter182 = 'Not enough parameters';
  rs_e_interpreter183 = 'Incompatible types: ''%0:s'' and ''%1:s''';
  rs_e_interpreter184 = 'Error loading library ''%s''';
  rs_e_interpreter185 = 'Invalid type of argument in call to function ''%s''';
  rs_e_interpreter186 = 'Invalid type of result in call to function ''%s''';
  rs_e_interpreter187 = 'Can''t get proc address for function ''%s''';
  rs_e_interpreter188 = 'Invalid type of argument in call to function ''%s''';
  rs_e_interpreter189 = 'Invalid type of result in call to function ''%s''';
  rs_e_interpreter190 = 'Invalid calling convention for function ''%s''';

  rs_e_interpreter201 = 'Calling ''%0:s'' failed: ''%1:s''';

  rs_e_interpreter301 = 'Expression';
  rs_e_interpreter302 = 'Identifier';
  rs_e_interpreter303 = 'Declaration';
  rs_e_interpreter304 = 'End of File';
  rs_e_interpreter305 = 'Class Declaration';
  rs_e_interpreter306 = 'Integer Constant''';
  rs_e_interpreter307 = 'Integer Value';
  rs_e_interpreter308 = 'String Constant';
  rs_e_interpreter309 = 'Statement';

  rs_e_interpreter401 = 'Implementation of unit not found';
  rs_e_interpreter402 = 'Array and Record types are not allowed as procedure/function parameter';

  rs_ex_or_x = ''' or ''';

resourcestring
  rs_e_no_report_proc = 'Procedure "JvInterpreterRunReportPreview" not found';
  rs_e_no_report_proc2 = 'Procedure "JvInterpreterRunReportPreview2" not found';

resourcestring
  rs_save_current_tree = 'Save Current Tree';
  RsSearch = 'Search';
  rs_search_for = 'Search for:';
  rs_no_mores_found = 'No more %s found';

  rs_e_invalid_reduction = 'Invalid reduction';
  rs_e_bad_token_state = 'Bad token state';
  rs_tree_view_files = 'TreeView Files';
  rs_new_node = 'new node';
  rs_new = 'new';
  rs_recalculate_err = 'Error in: %s';

resourcestring
  rs_no_joystick_driver = 'The joystick driver is not present.';
  rs_cannot_capture_joystick = 'Cannot capture the joystick';
  rs_joystick_unplugged = 'The specified joystick is not connected to the system.';
  rs_joystick_error_param = 'The specified joystick device identifier is invalid.';

  rs_e_joystick_error = 'Unable to initialize joystick driver';

resourcestring
  rs_e_not_for_mdi = 'MDI forms are not allowed';
  rs_e_pixel_format_not_implemented = 'BitmapToMemoryStream: pixel format not implemented';
  rs_e_bit_count_not_implemented = 'BitmapToMemoryStream: bit count not implemented';
  rs_e_cant_get_short_cut = 'Target FileName for ShortCut %s not available';
  rs_e_bad_graphic_signature = 'Bad Graphic Signature';
  rs_e_child_control_missing = 'Child control is nil';

resourcestring
  rs_e_owner_link_error = 'Cannot link to owner control';

resourcestring
  rs_e_unable_to_locate_mode = 'Unable to locate specified node';
  rs_e_tag_not_found = 'TJvCustomLinkLabel.UpdateDynamicTag: Tag not found';

resourcestring
  rs_e_no_more_elements_to_return =
    'TElementEnumerator.GetNextElement: No more elements to return';
  rs_e_unsupported_state = 'TDefaultParser.ParseNode: Unsupported state';

resourcestring
  rs_e_no_more_words = 'TWordEnumerator.GetNext: No more words to return';
  rs_e_unsupported = 'TTextHandler.EmptyBuffer: Unsupported TParentTextElement descendant encountered';

resourcestring
  rs_e_cannot_be_instantiated = 'This class cannot be instantiated';

resourcestring
  rs_et_node_get_node_type_unknown_class = 'TNode.GetNodeType: Unknown class';
  rs_e_no_more_nodes_to_return = 'No more nodes to return';
  rs_e_no_more_records_to_return = 'No more records to return';
  rs_e_word_info_index_out_of_bounds = 'TStringNode.GetWordInfo: Index out of bounds';

resourcestring
  rs_e_too_many_columns = 'TJvListView.GetColumnsOrder: too many columns';

resourcestring
  rs_registration_caption = 'Registration';
  rs_app_title_label = 'Application "%s"';
  rs_hint_label = 'Type your user name and password to enter the application';
  rs_user_name_label = '&User name:';
  rs_password_label = '&Password:';
  rs_unlock_caption = 'Unlock application';
  rs_unlock_hint = 'Type your password to unlock the application';

resourcestring
  rs_attachment_not_found = 'Attached file "%s" not found';
  rs_recip_not_valid = 'Recipient %s has invalid address';
  rs_no_client_installed = 'There is no MAPI-enabled client on the machine';
  rs_no_user_logged = 'There must be a user logged before call this function';

resourcestring
  rs_e_mem_no_records = 'No data found';

  rs_e_record_duplicate = 'Record already exists.';

  rs_e_record_inexistent = 'Record not found.';

  rs_e_insert_error = 'Unable to append the record.';

  rs_e_update_error = 'Unable to modify the record.';

  rs_e_delete_error = 'Unable to erase the record.';

resourcestring
  rs_e_cannot_hook_twice = 'JvMouseGesture Fatal: You cannot hook this event twice';

resourcestring
  rs_e_error_mru_creating = 'Unable to create MRU';
  rs_e_error_mru_unicode = 'Windows NT required for Unicode in MRU';

resourcestring
  rs_e_duplicates_not_allowed_in_mru_list = 'Duplicates not allowed in MRU list';

resourcestring
  rs_e_no_thread_manager = 'No ThreadManager specified';
  rs_e_operator_not_available = 'Operation not available while thread is active';
  rs_e_cannot_change_property_section = 'Cannot change property of active section';
  rs_e_cannot_change_property_buffer = 'Cannot change property of active buffer';

resourcestring
  rs_e_method_only_for_main_thread = '%s method can only be used by the main VCL thread';

resourcestring
  rs_e_semaphore_failure = 'Semaphore failure (%d)';
  rs_e_semaphore_abandoned = 'Semaphore was abandoned';
  rs_e_thread_abandoned = 'Thread was abandoned';

resourcestring
  rs_e_cur_thread_is_part_of_manager = 'Current MTThread is part of the MTManager';
  rs_e_check_terminate_called_by_wrong_thread =
    'CheckTerminate can only be called by the same thread';
  rs_e_thread_not_initialized_or_waiting = 'Cannot run: thread is not Initializing or Waiting';
  rs_e_cannot_change_name_of_other_active_thread = 'Cannot change name of other active thread';
  rs_e_release_of_unused_ticket = 'Release of unused ticket';

resourcestring
  rs_error_connection = 'Unable to connect';
  rs_multi_agent = 'TJvMultiHTTPGrabber Delphi Component';

resourcestring
  rs_e_unsupported_button_type = 'ButtonType not supported';

resourcestring
  rs_log_error = 'Error';
  rs_log_warning = 'Warning';
  rs_log_information = 'Information';
  rs_log_success_audit = 'Success Audit';
  rs_log_failure_audit = 'Failure Audit';
  rs_log_user_sid_not_found = 'User SID not found';

resourcestring
  rs_e_attribute_index_out_of_bounds = '%d is not a valid attribute index';
  rs_e_selection_index_out_of_bounds = '%d is not a valid selection index';

resourcestring
  rs_drag_to_floating = 'Drag to floating';

resourcestring
  rs_color_window = 'Color Window';

  rs_drag_to_float = 'Drag to float';

resourcestring
  RsNoneColorCaption = 'No Color';
  RsDefaultColorCaption = 'Automatic';
  RsCustomColorCaption = 'Other Colors...';

resourcestring
  rs_ods_open_fetch = 'Open / Fetch : ';
  rs_ods_current_record = 'Current Record : ';
  rs_ods_rows_fetched_continue = '%d rows fetched. Continue ? ';
  rs_ods_continue_yes = '&Yes';
  rs_ods_continue_pause = '&Pause';
  rs_ods_continue_no = '&No';
  rs_ods_continue_close = '&Close';
  rs_ods_continue_all = '&All';
  rs_ods_goto_last_fetch_records = 'Goto Last - Fetch Records';
  rs_ods_fetch_records = 'Fetch Records';
  rs_ods_open_query_fetch_records = 'Open Query - Fetch Records';
  rs_ods_fetch_records_cancel = 'Fetch Records - Cancel';
  rs_ods_open_query = 'Open Query';
  rs_ods_open_query_cancel = 'Open Query - Cancel';
  rs_ods_refresh_query_fetch_records = 'Refresh Query - Fetch Records';
  rs_ods_refresh_query = 'Refresh Query';
  rs_ods_refresh_query_cancel = 'Refresh Query - Cancel';

resourcestring
  rs_e_invalid_value = 'Value must be greater than zero';

resourcestring
  rs_painter_quick_backdrops = 'Painter Quick Backdrops';
  rs_enter_name = 'Enter Name:';
  rs_no_item_selected = 'No item selected!';
  rs_error_in_presets = 'Error in Presets';

resourcestring
  rs_err_parameter_must_be_entered = 'Parameter "%s" must be entered!';

  rs_history_select_path = 'History';

  rs_dialog_caption = '';
  rs_cancel_button = '&Cancel';
  rs_history_load_button = '&Load';
  rs_history_save_button = '&Save';
  rs_history_clear_button = 'Cl&ear';
  rs_history_load_caption = 'Load Parameter Settings';
  rs_history_save_caption = 'Save Parameter Settings';
  rs_history_clear_caption = 'Manage Parameter Settings';

  rs_e_no_parameters_defined = 'TJvParameterList.ShowParameterDialog: No Parameters defined';
  rs_e_add_object_wrong_object_type = 'TJvParameterList.AddObject: Wrong object type';
  rs_e_add_object_search_name_not_defined = 'TJvParameterList.AddObject: SearchName not defined';
  rs_e_add_object_duplicate_search_names_not_allowed =
    'TJvParameterList.AddObject: Duplicate SearchNames ("%s") not allowed';
  rs_e_create_win_controls_on_win_control_duplicate_before_after_not_allowed =
    'TJvParameterList.CreateWinControlsOnWinControl: %s "%s" already used';

resourcestring

  rs_err_parameter_is_not_a_valid_number = 'Parameter %0:s: %1:s is not a valid number value!';
  rs_err_parameter_must_be_between = 'Parameter %0:s: %1:s must be between %2:s and %3:s!';
  rs_err_parameter_file_does_not_exist = 'Parameter %0:s: The file "%1:s" does not exist!';
  rs_err_parameter_file_exist_overwrite = 'Parameter %0:s: The file "%1:s" exists! Overwrite?';
  rs_err_parameter_directory_not_exist = 'Parameter %0:s: The directory "%1:s" does not exist!';

resourcestring
  rs_select_caption = 'Select...';

resourcestring
  rs_new_object = 'New';

resourcestring
  rs_jv_patcher_editor_comparing_filesd = 'Jv - Patcher Editor: Comparing files %d%%';
  rs_jv_patcher_editor_end_step = 'Jv - Patcher Editor: end step ...';
  rs_err_jv_patcher_editor_invalid_filename =
    'Invalid filename(s). Please specify valid filenames for both source and destination and try again.';

resourcestring
  rs_pcx_extension = 'pcx';
  rs_pcx_filter_name = 'PCX Image';

  rs_e_pcx_unknown_format = 'PCX: Unknown format';
  rs_e_pcx_palette_problem = 'PCX: Unable to retrieve palette';
  rs_e_pcx_invalid = 'PCX: Invalid PCX file';

resourcestring
  rs_wrong_os = 'TJvPerfMon95 component is intended for Win95/98 only';

  rs_e_cant_open_perf_key = 'Performance registry key not found';
  rs_e_cant_start = 'Cannot start performance statistics (%s)';
  rs_e_cant_stop = 'Cannot stop performance statistics (%s)';
  rs_e_key_not_exist = 'Specified key "%s" does not exist';

resourcestring
  rs_next_year_hint = 'Next Year|';
  rs_next_month_hint = 'Next Month|';
  rs_prev_year_hint = 'Previous Year|';
  rs_prev_month_hint = 'Previous Month|';

resourcestring
  rs_e_fmt_res_not_found = 'Resource not found: %s';

resourcestring
  rs_e_err_empty_ext = 'Extension may not be empty';
  rs_e_plugin_package_not_found = 'Plugin package not found: %s';
  rs_e_register_plugin_not_found = 'Plugin function %0:s not found in %1:s';
  rs_e_register_plugin_failed = 'Calling %0:s in %1:s failed';

resourcestring
  rs_url_powered_by_jcl = 'http://jcl.delphi-jedi.org/';
  rs_url_powered_by_jvcl = 'http://jvcl.delphi-jedi.org/';

resourcestring
  rs_total_elapsed_timedms = '%0:s -  total elapsed time: %1:d (ms)';
  rs_text_formatsasctxtinfdoc_all_files = 'Text formats|*.asc;*.txt;*.inf;*.doc|All files|*.*';
  rs_def_caption = 'Profiler 32 Report';
  rs_def_header = 'Profiler 32 run %0:s by "%1:s" (machine %2:s).';

  rs_e_max_number_of_i_ds_exceededd = 'Max number of ID''s exceeded (%d)';
  rs_e_max_stack_size_exceededd = 'Max stack size exceeded (%d)';

resourcestring
  rs_pv_failed_unable_to_connect_to = 'Failed: Unable to connect to %s';
  rs_pv_failed_unable_to_get = 'Failed: Unable to get %s';
  rs_pv_download_failed = 'Failed: %s';
  rs_pv_default_versioninfo_file_name = 'versioninfo.ini';
  rs_pv_temp_file_name_extension = '.temp';
  rs_pv_sice_b = '%6f B';
  rs_pv_sice_kb = '%6.2f KB';
  rs_pv_sice_mb = '%6.2f MB';
  rs_pv_sice_gb = '%6.2f GB';
  rs_pvc_release_type_alpha = 'Alpha';
  rs_pvc_release_type_beta = 'Beta';
  rs_pvc_release_type_production = 'Production';

  rs_pvc_downloading = 'Downloading ...';
  rs_pvc_dialog_caption = '%s Upgrade Check';
  rs_pvc_dialog_execute_button = '&Execute';
  rs_pvc_new_version_available = 'A new version (%0:s) of %1:s is available!';
  rs_pvc_choose_which_version = 'Which &version do you want to install?';
  rs_pvc_choose_operation = '&Choose Operation';
  rs_pvc_operation_ignore = 'I&gnore';
  rs_pvc_operation_download_only = 'Download/Copy &Only';
  rs_pvc_operation_download_install = 'Download/Copy and &Install';
  rs_pvc_what_new_in_s = 'What''s new in %s';
  rs_pvc_changes_between = 'Changes between %0:s and %1:s';
  rs_pvc_file_download_not_successful =
    'The file download was not successful!' + sLineBreak + 'Please try again manually.';
  rs_pvc_download_successful_install_manually =
    'The file download was successful.' + sLineBreak + 'Install manually from: %s';
  rs_pvc_error_starting_setup = 'Error starting the setup process.';
  rs_pvc_download_successfull_install_now =
    'The file download was successful.' + sLineBreak + 'Do you want to close and install?';
  rs_pv_info_button_caption = 'Info';
  rs_program_version_info_property_hint_program_release_date = 'Date of Release ';
  rs_program_version_info_property_hint_program_size = 'Size of the installer in bytes ';
  rs_program_version_info_property_hint_program_release_type =
    'Release type of the version.'#13#10 +
    'In the update dialog there are only the highest version numbers for each type visible.'#13#10 +
    'The type must be higher then AllowedReleaseType property of the TJvProgramVersionCheck component';
  rs_program_version_info_property_hint_version_description =
    'This is a description field which could be shown in the update dialog via the version info button.';
  rs_program_version_info_property_hint_program_version =
    'Program version in the format <main>.<sub>.<release>.<build> This property is compared with the fileversion properties of the current application.';
  rs_program_version_info_property_hint_program_location_file_name =
    'File name of the installer file ';
  rs_program_version_info_property_hint_program_location_path =
    'Path where the installer of the version could be found. This could be a absolute path or a relative path to the location of the version list';
  rs_program_version_info_property_hint_local_installer_params =
    'List of parameters for the execution of the installer file';
  rs_program_version_info_property_hint_download_password =
    'Flag to define whether a password is required for the download or not';
  rs_program_version_info_object_hint =
    'Class to collect all informations about a program version'#13#10 +
    'These informations will be stored in a file on the remote site';
  rs_program_version_history_property_hint_alpha =
    'Auto calculated version number of the highest alpha version';
  rs_program_version_history_property_hint_beta =
    'Auto calculated version number of the highest beta version';
  rs_program_version_history_property_hint_production =
    'Auto calculated version number of the highest production version';
  rs_program_version_history_object_hint =
    'Class to define a list of program version informations. This class is used ' +
    'to detect which versions are available. Allso the informations will be used ' +
    'in the version info dialog';
  rs_program_version_history = 'Program Version History';

resourcestring
  rs_jv_property_store_mutex_store_properties_procedure_name =
    'TJvCustomPropertyStore.StoreProperties:';
  rs_jv_property_store_mutex_load_properties_procedure_name =
    'TJvCustomPropertyStore.LoadProperties:';
  rs_jv_property_store_mutex_load_store_properties_procedure_name =
    'TJvCustomPropertyStore.LoadStoreProperties:';
  rs_jv_property_store_enter_mutex_timeout = '%s: Mutex Timeout';

resourcestring
  rs_property_store_editor_dialog_button_ok = '&Ok';
  rs_property_store_editor_dialog_button_cancel = '&Cancel';
  rs_property_store_editor_list_button_insert = '&Insert';
  rs_property_store_editor_list_button_copy = '&Copy';
  rs_property_store_editor_list_button_edit = '&Edit';
  rs_property_store_editor_list_button_delete = '&Delete';
  rs_property_store_editor_list_button_up = '&Up';
  rs_property_store_editor_list_button_down = 'Do&wn';
  rs_property_store_editor_list_button_sort_up = 'Sort &Asc';
  rs_property_store_editor_list_button_sort_down = 'Sort Desc';
  rs_property_store_editor_dialog_caption_edit_properties = 'Edit Properties';
  rs_property_store_editor_delete_entry = 'Delete Entry?';

resourcestring
  rs_ea_print_preview_component_must_be_assigne =
    'A PrintPreview component must be assigned in CreatePreview!';
  rs_ea_rich_edit_component_must_be_assigned_in_c =
    'A RichEdit component must be assigned in CreatePreview!';
  rs_e_cannot_perfrom_this_operation_while_prin = 'Cannot perfrom this operation while printing!';
  rs_e_printer_not_assigned = 'Printer not assigned!';
  rs_e_no_print_preview_assigned = 'No PrintPreview assigned!';

resourcestring
  rs_ras_dll_name = 'RASAPI32.DLL';

  rs_e_ras_error = 'RAS: Unable to find RasApi32.dll';

resourcestring
  rs_default_caption = '(Default)';
  rs_my_computer = 'My Computer';
  rs_default_no_value = '(value not set)';
  rs_unknown_caption = '(Unknown)';

resourcestring
  rs_rtf_filter = 'Rich Text Format (*.rtf)|*.rtf';
  rs_text_filter = 'Plain text (*.txt)|*.txt';

  rs_e_conversion_error = 'Conversion error %.8x';
  rs_e_conversion_busy = 'Cannot execute multiple conversions';
  rs_e_could_not_init_converter = 'Could not initialize converter';
  rs_e_disk_full = 'Out of space on output';
  rs_e_doc_too_large = 'Conversion document too large for target';
  rs_e_invalid_doc = 'Invalid document';
  rs_e_invalid_file = 'Invalid data in conversion file';
  rs_e_no_memory = 'Out of memory';
  rs_e_open_conv_err = 'Error opening conversion file';
  rs_e_open_except_err = 'Error opening exception file';
  rs_e_open_in_file_err = 'Could not open input file';
  rs_e_open_out_file_err = 'Could not open output file';
  rs_e_read_err = 'Error during read';
  rs_e_user_cancel = 'Conversion cancelled by user';
  rs_e_write_err = 'Error during write';
  rs_e_write_except_err = 'Error writing exception file';
  rs_e_wrong_file_type = 'Wrong file type for this converter';

resourcestring
  rs_e_boolean_stack_overflow = 'Boolean stack overflow';
  rs_e_boolean_stack_underflow = 'Boolean stack underflow';
  rs_e_program_stopped = 'Program stopped';
  rs_e_unterminated_include_directive_nears = 'Unterminated include directive near %s';
  rs_e_onget_unit_event_handler_is_not_assigned = 'OngetUnit event handler is not assigned';
  rs_e_could_not_include_units = 'Could not include unit %s';
  rs_e_unterminated_comment_nears = 'Unterminated comment near %s';
  rs_e_unterminated_procedure_nears = 'Unterminated procedure near %s';
  rs_e_variables_allready_defineds = 'Variable %0:s already defined;%1:s';
  rs_e_variables_is_not_yet_defineds = 'Variable %0:s is not yet defined;%1:s';
  rs_e_procedures_nears = 'Procedure %0:s near %1:s';
  rs_e_undefined_procedures = 'Undefined procedure %s';
  rs_e_could_not_find_end_of_procedure = 'Could not find end of procedure';

resourcestring
  rs_e_variables_is_not_initialized = 'Variable %s is not initialized';
  rs_e_division_by_zero_error = 'Division by zero error';
  rs_e_missingendselect = 'Missing "endselect"';

resourcestring
  rs_e_structure_stack_is_empty = 'Structure stack is empty';
  rs_e_schedule_is_active_reading_a_new_schedule =
    'Schedule is active. Reading a new schedule can only be done on inactive schedules';
  rs_e_schedule_is_active_storing_of_a_schedule_c =
    'Schedule is active. Storing of a schedule can only be done on inactive schedules';
  rs_e_not_implemented_ = 'not implemented';
  rs_e_not_a_schedule = 'Not a schedule';
  rs_e_unknown_schedule_versions = 'Unknown schedule version ($%s)';
  rs_e_unexpected_structure = 'Unexpected structure';
  rs_e_incorrect_identifier_found = 'Incorrect identifier found';
  rs_e_incorrect_structure = 'Incorrect structure found';

resourcestring
  rs_e_cannot_restart = 'Cannot restart: Event is being triggered or is executing';

resourcestring
  rs_right_click_and_choose_add_band = 'Right click and choose "Add band"';

  rs_et_jv_scroll_max_band_can_be_put_only_into_t_jv =
    'TJvScrollMaxBand can be put only into TJvScrollMax component';
  rs_et_jv_scroll_max_can_contain_only_t_jv_scroll =
    'TJvScrollMax can contain only TJvScrollMaxBand components';
  rs_e_controls_not_a_child_ofs = 'Control %0:s not a child of %1:s';

resourcestring
  rs_e_invalid_class = 'Invalid class';
  rs_e_invalid_mapping_file = 'Invalid mapping file';
  rs_e_duplicate_digit_class = 'Duplicate DigitClass registered';

resourcestring
  rs_the_current_character_has_been_modified_a =
    'The current character has been modified. Apply changes?';
  rs_the_current_mapping_has_been_modified_sav =
    'The current mapping has been modified. Save changes to file?';
  rs_segmented_led_display_mapping_filessdms =
    'Segmented LED display mapping files (*.sdm)|*.sdm|All files (*.*)|*.*';
  rs_select_character = 'Select character...';
  rs_specify_a_new_character = 'Specify a new character';

resourcestring
  rs_e_no_files_specified_to_t_jv_sh_file_operatio =
    'No files specified to TJvSHFileOperation Execute function';

resourcestring
  rs_e_auto_speedbar_mode = 'Cannot set this property value while Position is bpAuto';

resourcestring
  rs_customize_speedbar = 'Customize Speedbar';
  rs_avail_buttons = '&Available buttons:';
  rs_speedbar_categories = '&Categories:';
  rs_speedbar_edit_hint = 'To add command buttons, drag and drop buttons onto the SpeedBar.' +
    ' To remove command buttons, drag them off the SpeedBar.';

resourcestring
  rs_e_no_spell_checker_available = 'No IJvSpellChecker implementation available!';

resourcestring
  rs_e_no_dictionary_loaded = 'No dictionary loaded';

resourcestring
  rs_e_out_of_range_float = 'Value must be between %0:g and %1:g';

resourcestring
  rs_e_invalid_control_selection = 'Invalid control selection';

resourcestring
  rs_edit_sticker_caption = 'Edit sticker';

resourcestring
  rs_e_no_item_found_with_name = 'No item found with name "%s"';

resourcestring
  rs_e_cannot_load_resource = 'Cannot load resource: %s';
  rs_e_incorrect_string_format = 'Base64: Incorrect string format';

resourcestring
  rs_e_invalid_partner = 'TJvSyncSplitter.SetPartner: cannot set Partner to Self!';

resourcestring
  rs_sys_requirements_caption = 'System Requirements for %s';
  rs_min_color_depth_req =
    'The color depth must be at least %1:d bits per pixel, but is only %0:d bits per pixel.';
  rs_max_color_depth_req =
    'The color depth cannot be more than %1:d bits per pixel, but is %0:d bits per pixel.';
  rs_between_color_depth_req =
    'The color depth must be between %1:d and %2:d bits per pixel, but is %0:d bits per pixel.';
  rs_min_screen_x_req =
    'The horizontal screen resolution must be at least %1:d pixels, but is only %0:d pixels.';
  rs_max_screen_x_req =
    'The horizontal screen resolution cannot be more than %1:d pixels, but is %0:d pixel.';
  rs_between_screen_x_req =
    'The horizontal screen resolution must be between %1:d and %2:d pixels, but is %0:d pixel.';
  rs_min_screen_y_req =
    'The vertical screen resolution must be at least %1:d pixels, but is only %0:d pixels.';
  rs_max_screen_y_req =
    'The vertical screen resolution cannot be more than %1:d pixels, but is %0:d pixel.';
  rs_between_screen_y_req =
    'The vertical screen resolution must be between %1:d and %2:d pixels, but is %0:d pixel.';
  rs_min_refresh_req = 'The video refresh rate must be at least %1:d Hertz, but is only %0:d Hertz.';
  rs_max_refresh_req = 'The video refresh rate cannot be more than %1:d Hertz, but is %0:d Hertz.';
  rs_between_refresh_req =
    'The video refresh rate must be between %1:d and %2:d Hertz, but is %0:d Hertz.';
  rs_windows_version_req = 'This version of Windows is not supported.';
  rs_system_font_small_req = 'The system does not use small fonts.';
  rs_system_font_big_req = 'The system does not use big fonts.';

resourcestring
  rs_e_already_hooked = 'TJvSystemPopup.Hook: already hooked';

resourcestring
  rs_e_invalid_prime_time_start_time = 'Invalid PrimeTime StartTime';
  rs_e_invalid_prime_time_end_time = 'Invalid PrimeTime EndTime';
  rs_e_column_index_out_of_bounds = 'Column index out of bounds';
  rs_e_row_index_out_of_bounds = 'Row index out of bounds';
  rs_e_map_col_not_found_for_appointment = 'Map column not found for appointment';
  rs_e_corrupt_appointment_map = 'Corrupt appointment map';
  rs_e_grid_granularity_cannot_be_greater =
    'Grid granularity cannot be greater ' + 'than the time block granularity';
  rs_e_time_block_granularity_must_be_evenly =
    'Time block granularity must be evenly ' + 'divisible by the grid granularity';
  rs_e_time_blocks_must_begin_exactly_on =
    'Time blocks must begin exactly on ' + 'a grid time division';
  rs_e_grid_end_time_cannot_be_prior_to_grid_start =
    'GridEndTime cannot be prior to GridStartTime';
  rs_e_grid_start_time_cannot_be_after_grid_end_ti = 'GridStartTime cannot be after GridEndTime';
  rs_e_invalid_rowd = 'Invalid row (%d)';
  rs_e_there_is_no_data_to_print = 'There is no data to print';
  rs_e_no_page_info_exists = 'No page info exists.  ' + 'Document must be prepared';
  rs_ea_time_block_name_cannot_be_null = 'A time block name cannot be null';
  rs_e_another_time_block_with_the_name = 'Another time block with the name "%s" already exists';
  rs_ea_time_block_with_the_names_does_not_exist =
    'A time block with the name "%s" does not exist';

resourcestring
  rs_this_is_the_major_scale = 'This is the Major Scale';
  rs_this_is_the_minor_scale = 'This is the Minor Scale';

resourcestring
  rs_e_cell_dates_cannot_be_changed = 'Cell Dates cannot be changed';
  rs_e_cell_map_has_been_corrupteds = 'Cell map has been corrupted %s';
  rs_e_cell_object_not_assigned = 'Cell object not assigned';
  rs_e_invalid_col_indexd = 'Invalid col index (%d)';
  rs_e_invalid_row_indexd = 'Invalid row index (%d)';
  rs_e_appt_index_out_of_boundsd = 'Appt index out of bounds (%d)';
  rs_e_cell_cannot_be_split = 'Cell cannot be split';
  rs_ea_subcell_cannot_be_split = 'A subcell cannot be split';
  rs_glance_main_title = '(Title)';

resourcestring
  rs_e_glance_control_not_assigned = 'GlanceControl not assigned';

resourcestring
  rs_e_could_not_create_custom_image_map =
    'Could not create CustomImageMap.  ' + 'Appointment not assigned';
  rs_e_could_not_create_appointment_object =
    'Could not create Appointment object.  ' + 'ScheduleManager not assigned';
  rs_e_schedule_manager_notification_failed_sc =
    'ScheduleManager notification failed.  ScheduleManager not assigned';
  rs_e_schedule_notification_failed =
    'Schedule notification failed.  ' + 'Schedule not assigned';
  rs_e_invalid_start_and_end_times = 'Invalid start and end times';
  rs_e_invalid_start_and_end_dates = 'Invalid start and end dates';
  rs_e_appointment_notification_failed =
    'Appointment notification failed.  ' + 'Appointment not assigned';
  rs_e_could_not_create_new_appointment =
    'Could not create new appointment. ' + 'Appointment with given ID already exists';
  rs_e_invalid_trigger_for_refresh_controls = 'Invalid Trigger for RefreshControls';
  rs_e_invalid_scope_in_reconcile_refresh = 'Invalid Scope in ReconcileRefresh';
  rs_e_could_not_retrieve_schedule =
    'Could not retrieve schedule.  ' + 'ScheduleManager not assigned';
  rs_e_could_not_release_schedule =
    'Could not release schedule.  ' + 'ScheduleManager not assigned';
  rs_e_could_not_create_a_document_because_a =
    'Could not create a document because a ' + 'document already exists';
  rs_e_could_not_finish_document_because_no =
    'Could not finish document because no ' + 'document has been created';
  rs_e_document_does_not_exist = 'Document does not exist';
  rs_e_document_pages_cannot_be_accessed_if =
    'Document pages cannot be accessed if ' + 'printing directly to the printer';
  rs_e_document_pages_are_inaccessible_until =
    'Document pages are inaccessible until ' + 'the document has been finished';
  rs_e_could_not_retrieve_page_count =
    'Could not retrieve page count ' + 'because document does not exist';
  rs_e_only_a_finished_document_can_be_printed = 'Only a finished document can be printed';
  rs_e_there_are_no_pages_to_print = 'There are no pages to print';
  rs_e_document_must_be_finished_to_save_to_file = 'Document must be Finished to save to file';
  rs_e_this_property_cannot_be_changed_if_a =
    'This property cannot be changed if a ' + 'document exists';
  rs_e_could_not_create_t_jv_tf_printer_page_layou =
    'Could not create TJvTFPrinterPageLayout ' + 'because aPrinter must be assigned';
  rs_e_invalid_footer_heightd = 'Invalid Footer Height (%d)';
  rs_e_invalid_header_heightd = 'Invalid Header Height (%d)';

resourcestring
  rs_e_matrix_must_be_empty = 'Matrix must be empty before setting null value';

resourcestring
  rs_e_result_does_not_fall_in_month = 'Result does not fall in given month';
  rs_e_invalid_month_value = 'Invalid Month Value (%d)';
  rs_e_invalid_day_of_week_value = 'Invalid value for day of week (%d)';

resourcestring
  rs_week_of = 'Week of %s';

resourcestring
  rs_e_not_at_jv_thread =
    'TJvCustomThreadDialogForm.SetConnectedThread: A thread must be a TJvThread-Component';

resourcestring
  rs_e_unknown_file_extension = 'Unknown file extension %s';
  rs_file_filters = '|PCX Files(*.pcx)|*.pcx|Targa Files(*.tga)|*.tga';
  rs_pcx_tga = '*.pcx;*.tga;';

resourcestring
  RsUnknown = 'Unknown';

resourcestring
  rs_cannot_change_in_timer_event = 'Cannot change %s in the timer event';

resourcestring
  rs_expired = 'The test period has expired, please register this application';

resourcestring
  rs_e_owner_must_be_t_jv_timer_list = 'Owner of TJvTimerEvents must be a TJvTimerList';

resourcestring
  rs_close_caption = '&Close';
  rs_next_caption = '&Next Tip';
  rs_tips_title = 'Tips and Tricks';
  rs_tips_header_text = 'Did you know...';
  rs_tips_check_box_text = '&Show Tips on Startup';
  rs_store_show_on_start_up = 'Show_On_Startup';

resourcestring
  rs_browse_caption = 'Browse';
  {$IFDEF MSWINDOWS}
  rs_default_filter = 'All files (*.*)|*.*';
  {$ENDIF MSWINDOWS}
  {$IFDEF UNIX}
  rs_default_filter = 'All files (*)|*';
  {$ENDIF UNIX}

  rs_e_date_min_limit = 'Enter a date before "%s"';
  rs_e_date_max_limit = 'Enter a date after "%s"';

resourcestring
  rs_error_canvas_not_assigned = 'Canvas not assigned';
  rs_empty_script = 'Empty script';
  rs_invalid_integer_ins = 'Invalid integer in %s';
  rs_invalid_color_ins = 'Invalid color in %s';
  rs_invalid_copy_mode = 'Invalid copy mode';
  rs_invalid_pen_mode = 'Invalid pen mode';
  rs_invalid_text_ins = 'Invalid text in %s';
  rs_missing_fontname = 'Missing fontname';
  rs_number_expected_ins = 'Number expected in %s';
  rs_number_stack_underflow = 'Number stack underflow';
  rs_number_stack_overflow = 'Number stack overflow';
  rs_missing_after_comment = 'Missing "}" after comment';
  rs_error_ins = 'Error in %s';
  rs_division_by_zero = 'Division by zero';
  rs_invalid_parameter_ins = 'Invalid parameter in %s';
  rs_symbols_is_not_defined = 'Symbol %s is not defined';
  rs_missing_after_block = 'Missing "]" after block';
  rs_stack_underflow_ins = 'Stack underflow in %s';
  rs_symbol_expected_after_if = 'Symbol expected after if';
  rs_can_not_take_sqrt_of = 'Can not take sqrt of 0';
  rs_not_allowed_ins = '0 not allowed in %s';
  rs_need_minimum_of_sides_ins = 'Need minimum of 3 sides in %s';
  rs_maximum_sides_exceeded_ins = 'Maximum 12 sides exceeded in %s';
  rs_token_expected = 'Token expected';
  rss_does_not_exist = '%s does not exist';
  rs_division_by_zero_not_allowed_in_in = 'Division by zero not allowed in in-';
  rs_stack_overflow = 'Stack overflow';
  rs_stack_underflow = 'Stack underflow';

resourcestring
  rs_cl_black = 'Black';
  rs_cl_maroon = 'Maroon';
  rs_cl_green = 'Green';
  rs_cl_olive = 'Olive green';
  rs_cl_navy = 'Navy blue';
  rs_cl_purple = 'Purple';
  rs_cl_teal = 'Teal';
  rs_cl_gray = 'Gray';
  rs_cl_silver = 'Silver';
  rs_cl_red = 'Red';
  rs_cl_lime = 'Lime';
  rs_cl_yellow = 'Yellow';
  rs_cl_blue = 'Blue';
  rs_cl_fuchsia = 'Fuchsia';
  rs_cl_aqua = 'Aqua';
  rs_cl_white = 'White';
  rs_cl_money_green = 'Money green';
  rs_cl_sky_blue = 'Sky blue';
  rs_cl_cream = 'Cream';
  rs_cl_med_gray = 'Medium gray';

  rs_cl_brown = 'Brown';
  rs_cl_olive_green = 'Olive Green';
  rs_cl_dark_green = 'Dark Green';
  rs_cl_dark_teal = 'Dark Teal';
  rs_cl_dark_blue = 'Dark Blue';
  rs_cl_indigo = 'Indigo';
  rs_cl_gray80 = 'Gray 80%';

  rs_cl_dark_red = 'Dark Red';
  rs_cl_orange = 'Orange';
  rs_cl_dark_yellow = 'Dark Yellow';
  rs_cl_blue_gray = 'Blue Gray';
  rs_cl_gray50 = 'Gray 50%';

  rs_cl_light_orange = 'Light Orange';
  rs_cl_sea_green = 'Sea Green';
  rs_cl_light_blue = 'Light Blue';
  rs_cl_violet = 'Violet';
  rs_cl_gray40 = 'Gray 40%';

  rs_cl_pink = 'Pink';
  rs_cl_gold = 'Gold';
  rs_cl_bright_green = 'Bright Green';
  rs_cl_turquoise = 'Turquoise';
  rs_cl_plum = 'Plum';
  rs_cl_gray25 = 'Gray 25%';

  rs_cl_rose = 'Rose';
  rs_cl_tan = 'Tan';
  rs_cl_light_yellow = 'Light Yellow';
  rs_cl_light_green = 'Light Green';
  rs_cl_light_turquoise = 'Light Turquoise';
  rs_cl_pale_blue = 'Pale Blue';
  rs_cl_lavender = 'Lavender';

  rs_cl_scroll_bar = 'Scrollbar';
  rs_cl_background = 'Desktop background';
  rs_cl_active_caption = 'Active window title bar';
  rs_cl_inactive_caption = 'Inactive window title bar';
  rs_cl_menu = 'Menu background';
  rs_cl_window = 'Window background';
  rs_cl_window_frame = 'Window frame';
  rs_cl_menu_text = 'Menu text';
  rs_cl_window_text = 'Window text';
  rs_cl_caption_text = 'Active window title bar text';
  rs_cl_active_border = 'Active window border';
  rs_cl_inactive_border = 'Inactive window border';
  rs_cl_app_work_space = 'Application workspace';
  rs_cl_highlight = 'Selection background';
  rs_cl_highlight_text = 'Selection text';
  rs_cl_btn_face = 'Button face';
  rs_cl_btn_shadow = 'Button shadow';
  rs_cl_gray_text = 'Dimmed text';
  rs_cl_btn_text = 'Button text';
  rs_cl_inactive_caption_text = 'Inactive window title bar text';
  rs_cl_btn_highlight = 'Button highlight';
  rs_cl3d_dk_shadow = 'Dark shadow 3D elements';
  rs_cl3d_light = 'Highlight 3D elements';
  rs_cl_info_text = 'Tooltip text';
  rs_cl_info_bk = 'Tooltip background';
  rs_gradient_active_caption = 'Gradient Active Caption';
  rs_gradient_inactive_caption = 'Gradient Inactive Caption';
  rs_hot_light = 'Hot Light';
  rs_menu_bar = 'Menu Bar';
  rs_menu_highlight = 'Menu Highlight';

resourcestring
  rs_file_not_found_fmt = 'File "%s" not found';

resourcestring
  rs_e_no_grabber_for_url = 'There is no grabber capable of handling URL: %s';
  rs_e_at_least_one_grabber_running =
    'There is at least one grabber running, you cannot change the URLs.';
  rs_e_grabber_not_stopped = 'The grabber is not stopped, you cannot change its URL.';

  rs_jedi_agent = 'JEDI-VCL';
  rs_default_output_file_name = 'output.txt';

resourcestring
  rs_e_base_too_big = 'Base > 36 not supported';
  rs_e_base_too_small = 'Base must be greater than 1';

resourcestring
  rs_e_insert_nil_validator = 'Cannot insert nil validator';
  rs_e_remove_nil_validator = 'Cannot remove nil validator';
  rs_e_validator_not_child = 'Validator is not owned by this component';
  rs_e_invalid_indexd = 'Invalid index (%d)';

resourcestring
  rs_no_valid_key_code = 'This is not a valid key code';
  rs_invalid_key_code = 'Invalid key code';

resourcestring
  rs_e_invalid_skin = 'Invalid skin';

resourcestring

  rs_e_function_not_supported = 'This function is not supported by your version of Windows';
  rs_e_invalid_drive_char = 'Invalid drive (%s)';

resourcestring
  rs_e_owner_form = 'Owner must be of type TCustomForm';

resourcestring
  rs_first_button_caption = 'To &Start Page';
  rs_last_button_caption = 'To &Last Page';
  rs_finish_button_caption = '&Finish';
  rs_welcome = 'Welcome';
  rs_title = 'Title';
  rs_subtitle = 'Subtitle';

  rs_e_invalid_parent_control = 'The Parent should be TJvWizard or a descendant';
  rs_e_invalid_wizard_page = 'The pages belong to another wizard';

resourcestring
  rs_e_tiling_error = 'Tiling only works on images with dimensions > 0';

resourcestring
  rs_active_step_format = 'Step %0:d of %1:d';
  rs_back_to = 'Back to';
  rs_next_step = 'Next Step';

resourcestring
  rs_e_unknown_instruction = 'Unknown Instruction %s';
  rs_e_unexpected_end_of_query = 'Unexpected end of query';
  rs_e_unexpected_statement = 'Unexpected statement %s';

resourcestring
  rs_untitled = 'untitled';
  rs_untitled_fmt = '(%0:s %1:d)';
  rs_hint_shortcut_fmt = '%0:s (%1:s)';

resourcestring
  rs_copyright = 'Design eXperience. (c) 2002 M. Hoffmann Version ';
  rs_copyright2 = 'Design eXperience II - (c) 2002 M. Hoffmann Version ';
  rs_version = '2.0.1';

resourcestring
  rs_year_grid = 'YearGrid';
  rs_enter_year = 'Enter year (1999-2050):';
  rs_invalid_year = 'invalid year';
  rs_year = '&Year...';
  RsEdit = '&Edit';
  rs_color = '&Color...';
  rs_no_color = '&No Color';
  rs_save_all_info = '&Save All Info';
  rs_save_found_info = 'Save Found Info';
  rs_border_color = '&Border Color...';
  rs_book_mark_color = 'Book&Mark Color...';
  rs_find_item = '&Find...';
  rs_clear_find = 'Clear Find';
  rs_year_grid_find = 'YearGrid Find';
  rs_enter_seach_text = 'Enter seach text:';
  rs_founds = 'Found %s';
  rs_today = 'Today ';

resourcestring
  rs_invalid_filter_node_kind = 'Invalid filter node kind';
  rs_unknown_filter_operation = 'Unknown filter operator';
  rs_unknown_filter_function = 'Unknown filter function "%s"';
  rs_missing_filter_function_parameters = 'Missing filter function parameters for "%s"';

resourcestring
  rs_destroying_arrange_settings_not_allowed =
    'Your code tried to destroy the TJvPanel.ArrangeSettings ' +
    'objects leaving the panel in a broken state. Please fix your code by adding'#13#10#13#10 +
    '    if not ((Components[I] is TJvArrangeSettings) or'#13#10 +
    '            (Components[I] is TJvPanelHotTrackOptions)) then'#13#10#13#10 +
    'or by using the Controls[] array property if possible.';

  {$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/tags/JVCL3_39/run/JvResources.pas $';
    Revision: '$Revision: 12594 $';
    Date: '$Date: 2009-11-03 13:38:16 +0100 (mar., 03 nov. 2009) $';
    LogPath: 'JVCL\run'
  );
  {$ENDIF UNITVERSIONING}

implementation

{$IFDEF UNITVERSIONING}
initialization
  RegisterUnitVersion(HInstance, unit_versioning);

finalization
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
