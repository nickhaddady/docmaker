classdef LocalCmark < docmaker.MarkdownConverter
    %docmaker.LocalCmark  Local cmark-gfm Markdown converter
    %
    %   docmaker.LocalCmark uses the local cmark-gfm binary to convert
    %   Markdown to HTML. cmark-gfm is GitHub's reference implementation of
    %   GitHub Flavored Markdown, so output matches the GitHub Markdown API
    %   without making any network calls.
    %
    %   Requires cmark-gfm to be installed and on the system PATH.
    %   - Debian/Ubuntu: apt install cmark-gfm
    %   - macOS:         brew install cmark-gfm
    %   - Source:        https://github.com/github/cmark-gfm
    %
    %   c = docmaker.LocalCmark() creates a converter using the cmark-gfm
    %   binary found on PATH.
    %
    %   c = docmaker.LocalCmark(b) uses the binary at path b.

    %   Copyright 2026 The MathWorks, Inc.

    properties ( SetAccess = immutable )
        Binary
    end

    methods

        function obj = LocalCmark( binary )
            %LocalCmark  Local cmark-gfm Markdown converter

            arguments
                binary (1,1) string = "cmark-gfm"
            end

            obj.Binary = binary;

        end % constructor

        function doc = md2xml( obj, md )
            %md2xml  Convert Markdown to XML
            %
            %   x = md2xml(c,md) converts the Markdown md to the XML
            %   document x using the local cmark-gfm binary.

            arguments
                obj (1,1) docmaker.LocalCmark
                md (1,1) string
            end

            % Write markdown to a temp file (cmark-gfm reads stdin or file;
            % a file avoids any platform-specific shell-escaping issues)
            tmpIn = tempname + ".md";
            tmpOut = tempname + ".html";
            cleaner = onCleanup( @() cleanupTempFiles( tmpIn, tmpOut ) );
            writelines( md, tmpIn );

            % Run cmark-gfm with the GFM extensions that match the GitHub
            % Markdown API output: tables, strikethrough, autolinks, task
            % lists, and tagfilter (sanitizes <script>, <iframe>, etc.)
            fmt = """%s"" --extension table --extension strikethrough " + ...
                "--extension autolink --extension tasklist " + ...
                "--extension tagfilter --to html ""%s"" > ""%s""";
            cmd = sprintf( fmt, obj.Binary, tmpIn, tmpOut );
            [status, out] = system( cmd );
            if status ~= 0
                throw( MException( "docmaker:LocalCmarkFailed", ...
                    "cmark-gfm failed (status %d): %s", status, out ) )
            end

            xml = fileread( tmpOut );
            xml = strtrim( xml );

            % Close self-closing tags to ensure valid XML
            xml = docmaker.closetags( xml, "img" );
            xml = docmaker.closetags( xml, "hr" );
            xml = docmaker.closetags( xml, "br" );

            % Wrap in div
            parser = matlab.io.xml.dom.Parser();
            doc = parser.parseString( "<div>" + xml + "</div>" );
            doc.XMLStandalone = true;

        end % md2xml

    end % methods

end % classdef

function cleanupTempFiles( varargin )
    for ii = 1:nargin
        f = varargin{ii};
        if isfile( f )
            delete( f );
        end
    end
end % cleanupTempFiles
