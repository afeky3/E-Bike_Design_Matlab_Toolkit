function plan = buildfile
%BUILDFILE Build pipeline for E-Bike Design Toolkit.
%   Tasks: check, test, package

    plan = buildplan(localfunctions);

    plan("check").Dependencies = "";
    plan("test").Dependencies = "check";
    plan("package").Dependencies = "test";

    plan.DefaultTasks = "package";
end

function checkTask(~)
    %CHECK Run static analysis on all public functions (0 errors required).

    pkg_dir = fullfile(fileparts(mfilename('fullpath')), '+ebike');
    files = dir(fullfile(pkg_dir, '*.m'));

    n_errors = 0;
    for i = 1:length(files)
        filepath = fullfile(files(i).folder, files(i).name);
        info = checkcode(filepath, '-id');
        errors = info(contains({info.id}, 'Err'));
        if ~isempty(errors)
            n_errors = n_errors + length(errors);
            fprintf('ERRORS in %s:\n', files(i).name);
            for j = 1:length(errors)
                fprintf('  Line %d: %s\n', errors(j).line, errors(j).message);
            end
        end
    end

    % Also check +internal
    int_dir = fullfile(pkg_dir, '+internal');
    if isfolder(int_dir)
        int_files = dir(fullfile(int_dir, '*.m'));
        for i = 1:length(int_files)
            filepath = fullfile(int_files(i).folder, int_files(i).name);
            info = checkcode(filepath, '-id');
            errors = info(contains({info.id}, 'Err'));
            if ~isempty(errors)
                n_errors = n_errors + length(errors);
                fprintf('ERRORS in +internal/%s:\n', int_files(i).name);
                for j = 1:length(errors)
                    fprintf('  Line %d: %s\n', errors(j).line, errors(j).message);
                end
            end
        end
    end

    assert(n_errors == 0, 'Static analysis found %d error(s). Fix before packaging.', n_errors);
    fprintf('Static analysis passed: 0 errors.\n');
end

function testTask(~)
    %TEST Run all unit tests (all must pass).

    test_dir = fullfile(fileparts(mfilename('fullpath')), 'tests');
    suite = matlab.unittest.TestSuite.fromFolder(test_dir);

    runner = matlab.unittest.TestRunner.withTextOutput;
    results = runner.run(suite);

    n_failed = sum([results.Failed]);
    assert(n_failed == 0, '%d test(s) failed.', n_failed);
    fprintf('All %d tests passed.\n', length(results));
end

function packageTask(~)
    %PACKAGE Produce .mltbx toolbox artifact.

    root = fileparts(mfilename('fullpath'));
    prj_file = fullfile(root, 'ToolboxPackaging.prj');

    if ~isfile(prj_file)
        error('buildfile:noPrj', 'ToolboxPackaging.prj not found. Create it first.');
    end

    matlab.addons.toolbox.packageToolbox(prj_file);
    fprintf('Toolbox packaged successfully.\n');

    % Verify output exists
    mltbx_files = dir(fullfile(root, '*.mltbx'));
    assert(~isempty(mltbx_files), 'No .mltbx file produced.');
    fprintf('Output: %s (%.1f KB)\n', mltbx_files(1).name, mltbx_files(1).bytes/1024);
end
