FROM asciidoctor/docker-asciidoctor:1.108.1
RUN mkdir -p /build/lib
COPY lib /build/lib/
ENV RUBYOPT="-r/build/lib/rouge/openscad.rb"
RUN ruby -rrouge -e 'abort "OpenSCAD highlighting unavailable" unless Rouge::Lexer.find("openscad") && Rouge::Theme.find("openscad")'
